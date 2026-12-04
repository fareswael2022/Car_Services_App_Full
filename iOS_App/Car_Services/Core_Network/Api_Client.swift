import Foundation

/// Where the network layer reads and writes tokens (implemented by Core_Security's SessionTokenProvider).
protocol TokenProvider: AnyObject, Sendable {
    func accessToken() -> String?
    func refreshToken() -> String?
    func language() -> String
    func onTokensRefreshed(accessToken: String, refreshToken: String)
    func onSessionExpired()
}

struct MultipartPart: Sendable {
    let name: String
    let filename: String?
    let contentType: String
    let data: Data

    static func json(_ name: String, value: some Encodable) throws -> MultipartPart {
        let data = try JSONEncoder().encode(value)
        return MultipartPart(name: name, filename: nil, contentType: "application/json", data: data)
    }

    static func file(_ name: String, filename: String, mimeType: String, data: Data) -> MultipartPart {
        MultipartPart(name: name, filename: filename, contentType: mimeType, data: data)
    }
}

private let credentialPaths = ["/auth/login", "/auth/mfa/verify", "/auth/password", "/auth/mfa/enable", "/auth/mfa/setup", "/auth/logout"]

/// Serializes concurrent token refreshes so multiple 401s only trigger a single POST auth/refresh.
private actor RefreshCoordinator {
    private var inFlight: Task<TokenPair?, Never>?

    func refreshIfNeeded(sentToken: String?, tokens: TokenProvider, perform: @escaping @Sendable (String) async -> TokenPair?) async -> String? {
        if let current = tokens.accessToken(), current != sentToken {
            return current
        }
        if let task = inFlight {
            return await task.value?.accessToken
        }
        guard let refresh = tokens.refreshToken() else {
            tokens.onSessionExpired()
            return nil
        }
        let task = Task<TokenPair?, Never> { await perform(refresh) }
        inFlight = task
        let pair = await task.value
        inFlight = nil
        if let pair {
            tokens.onTokensRefreshed(accessToken: pair.accessToken, refreshToken: pair.refreshToken)
            return pair.accessToken
        } else {
            tokens.onSessionExpired()
            return nil
        }
    }
}

/// URLSession HTTP client mirroring Android Network_Factory + Api_Interceptors.
final class ApiClient: @unchecked Sendable {
    let baseURL: URL
    let tokens: TokenProvider
    let appVersion: String
    let debug: Bool

    private let session: URLSession
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let refresher = RefreshCoordinator()

    init(baseURL: URL, tokens: TokenProvider, appVersion: String = "0.1.0", debug: Bool = true) {
        self.baseURL = baseURL
        self.tokens = tokens
        self.appVersion = appVersion
        self.debug = debug

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }

    func send<T: Decodable>(
        _ method: String,
        _ path: String,
        query: [String: String?] = [:],
        body: (any Encodable)? = nil,
        headers: [String: String?] = [:]
    ) async throws -> T {
        let data = try await execute(method: method, path: path, query: query, body: body, multipart: nil, headers: headers, allowRefresh: true)
        if T.self == EmptyResponse.self {
            return EmptyResponse() as! T
        }
        if data.isEmpty, let empty = "{}" .data(using: .utf8), let decoded = try? decoder.decode(T.self, from: empty) {
            return decoded
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw ApiError.decoding(error.localizedDescription)
        }
    }

    func sendRaw(
        _ method: String,
        _ path: String,
        query: [String: String?] = [:],
        headers: [String: String?] = [:]
    ) async throws -> Data {
        try await execute(method: method, path: path, query: query, body: nil, multipart: nil, headers: headers, allowRefresh: true)
    }

    func sendMultipart<T: Decodable>(
        _ path: String,
        parts: [MultipartPart],
        headers: [String: String?] = [:]
    ) async throws -> T {
        let data = try await execute(method: "POST", path: path, query: [:], body: nil, multipart: parts, headers: headers, allowRefresh: true)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw ApiError.decoding(error.localizedDescription)
        }
    }

    /// Direct upload to a signed URL (e.g. attachment or training photo upload).
    func uploadRaw(urlString: String, method: String = "PUT", data: Data, contentType: String, headers: [String: String] = [:]) async throws {
        guard let url = URL(string: urlString) else { throw ApiError.network(URLError(.badURL)) }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.httpBody = data
        req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        do {
            let (_, response) = try await session.data(for: req)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw ApiError.http(status: http.statusCode, problem: nil)
            }
        } catch let err as ApiError {
            throw err
        } catch let err as URLError {
            throw ApiError.network(err)
        }
    }

    private func execute(
        method: String,
        path: String,
        query: [String: String?],
        body: (any Encodable)?,
        multipart: [MultipartPart]?,
        headers: [String: String?],
        allowRefresh: Bool
    ) async throws -> Data {
        let request = try buildRequest(method: method, path: path, query: query, body: body, multipart: multipart, headers: headers)
        let sentToken = request.value(forHTTPHeaderField: "Authorization")?.replacingOccurrences(of: "Bearer ", with: "")
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw ApiError.network(URLError(.badServerResponse))
            }
            if debug { print("[API] \(method) \(path) -> \(http.statusCode)") }
            if (200..<300).contains(http.statusCode) {
                return data
            }
            if http.statusCode == 401 && allowRefresh && !credentialPaths.contains(where: { request.url?.path.hasSuffix($0) == true }) {
                if let newAccess = await refresher.refreshIfNeeded(sentToken: sentToken, tokens: tokens, perform: { [weak self] refreshTok in
                    await self?.performRefresh(refreshTok)
                }) {
                    var retryHeaders = headers
                    retryHeaders["Authorization"] = "Bearer \(newAccess)"
                    return try await execute(method: method, path: path, query: query, body: body, multipart: multipart, headers: retryHeaders, allowRefresh: false)
                }
            }
            let problem = try? decoder.decode(Problem.self, from: data)
            throw ApiError.http(status: http.statusCode, problem: problem)
        } catch let err as ApiError {
            throw err
        } catch let err as URLError {
            throw ApiError.network(err)
        } catch {
            throw ApiError.network(URLError(.unknown))
        }
    }

    private func performRefresh(_ refreshToken: String) async -> TokenPair? {
        do {
            let req = try buildRequest(method: "POST", path: "auth/refresh", query: [:], body: RefreshRequest(refreshToken: refreshToken), multipart: nil, headers: [:], skipAuth: true)
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return nil }
            return try? decoder.decode(TokenPair.self, from: data)
        } catch {
            return nil
        }
    }

    private func buildRequest(
        method: String,
        path: String,
        query: [String: String?],
        body: (any Encodable)?,
        multipart: [MultipartPart]?,
        headers: [String: String?],
        skipAuth: Bool = false
    ) throws -> URLRequest {
        let trimmed = path.hasPrefix("/") ? String(path.dropFirst()) : path
        let fullURL = baseURL.appendingPathComponent(trimmed)
        var components = URLComponents(url: fullURL, resolvingAgainstBaseURL: false)
        let items = query.compactMap { k, v -> URLQueryItem? in v.map { URLQueryItem(name: k, value: $0) } }
        if !items.isEmpty { components?.queryItems = items }
        guard let url = components?.url else { throw ApiError.network(URLError(.badURL)) }

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue(tokens.language(), forHTTPHeaderField: "Accept-Language")
        req.setValue(appVersion, forHTTPHeaderField: "X-App-Version")

        for (k, v) in headers {
            if let v { req.setValue(v, forHTTPHeaderField: k) }
        }
        if !skipAuth, req.value(forHTTPHeaderField: "Authorization") == nil, let token = tokens.accessToken() {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if method == "POST", req.value(forHTTPHeaderField: "Idempotency-Key") == nil {
            req.setValue(UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        }

        if let multipart {
            let boundary = "Boundary-\(UUID().uuidString)"
            req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            req.httpBody = encodeMultipart(parts: multipart, boundary: boundary)
        } else if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try encoder.encode(AnyEncodable(body))
        }
        return req
    }

    private func encodeMultipart(parts: [MultipartPart], boundary: String) -> Data {
        var data = Data()
        for part in parts {
            data.append("--\(boundary)\r\n".data(using: .utf8)!)
            if let filename = part.filename {
                data.append("Content-Disposition: form-data; name=\"\(part.name)\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
            } else {
                data.append("Content-Disposition: form-data; name=\"\(part.name)\"\r\n".data(using: .utf8)!)
            }
            data.append("Content-Type: \(part.contentType)\r\n\r\n".data(using: .utf8)!)
            data.append(part.data)
            data.append("\r\n".data(using: .utf8)!)
        }
        data.append("--\(boundary)--\r\n".data(using: .utf8)!)
        return data
    }
}

private struct AnyEncodable: Encodable {
    private let encodeBlock: (Encoder) throws -> Void
    init(_ value: any Encodable) { encodeBlock = { try value.encode(to: $0) } }
    func encode(to encoder: Encoder) throws { try encodeBlock(encoder) }
}
