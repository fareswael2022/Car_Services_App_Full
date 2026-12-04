import Foundation

/// RFC 9457 problem+json returned by the backend for every error.
struct Problem: Codable, Sendable, Hashable {
    var code: String = "UNKNOWN"
    var detail: String? = nil
    var status: Int = 0
    var errors: JSONValue? = nil

    enum CodingKeys: String, CodingKey { case code, detail, status, errors }

    init(code: String = "UNKNOWN", detail: String? = nil, status: Int = 0, errors: JSONValue? = nil) {
        self.code = code; self.detail = detail; self.status = status; self.errors = errors
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        code = try c.decodeIfPresent(String.self, forKey: .code) ?? "UNKNOWN"
        detail = try c.decodeIfPresent(String.self, forKey: .detail)
        status = try c.decodeIfPresent(Int.self, forKey: .status) ?? 0
        errors = try c.decodeIfPresent(JSONValue.self, forKey: .errors)
    }
}

enum ApiResult<T: Sendable>: Sendable {
    case success(T)
    /// The server answered with an error, e.g. code = "INVALID_CREDENTIALS".
    case failure(Problem)
    /// No connection to the server at all.
    case networkError

    var value: T? {
        if case .success(let v) = self { return v }
        return nil
    }

    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }
}

enum ApiError: Error, Sendable {
    case http(status: Int, problem: Problem?)
    case network(URLError)
    case decoding(String)
}

/// Wraps an async API call and turns thrown errors into `ApiResult`.
func apiCall<T: Sendable>(_ block: () async throws -> T) async -> ApiResult<T> {
    do {
        return .success(try await block())
    } catch let error as ApiError {
        switch error {
        case .http(let status, let problem):
            return .failure(problem ?? Problem(code: "HTTP_\(status)", status: status))
        case .network:
            return .networkError
        case .decoding(let msg):
            return .failure(Problem(code: "DECODE_ERROR", detail: msg))
        }
    } catch is URLError {
        return .networkError
    } catch {
        return .networkError
    }
}
