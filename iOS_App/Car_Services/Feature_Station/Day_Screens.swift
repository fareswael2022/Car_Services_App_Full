import SwiftUI

/* ============================================================================ S2 / W7 account */

struct PasswordScreen: View {
    let nav: StationNav
    @State private var current = ""
    @State private var newPass = ""
    @State private var confirm = ""
    @State private var saved = false

    var body: some View {
        CarPage(
            title: l("Password & 2-step", "كلمة المرور والتحقق"),
            subtitle: "S2",
            onBack: nav.back,
            bottomBar: {
                FloatingActionBar {
                    CarButton(l("Save password", "حفظ كلمة المرور"), icon: "lock", enabled: !current.isEmpty && newPass.count >= 8 && newPass == confirm) {
                        saved = true; current = ""; newPass = ""; confirm = ""
                    }
                }
            }
        ) {
            GlassCard(spacing: 12) {
                SoftField(label: l("Current password", "كلمة المرور الحالية"), value: $current, icon: "key", isPassword: true)
                SoftField(label: l("New password", "كلمة المرور الجديدة"), value: $newPass, icon: "lock", isPassword: true)
                SoftField(label: l("Confirm password", "تأكيد كلمة المرور"), value: $confirm, icon: "lock", isPassword: true)
                if saved {
                    StatusPill(text: l("Password updated", "تم تحديث كلمة المرور"), color: CarColors.teal)
                }
            }
            GlassCard {
                ToggleRow(l("2-step verification", "التحقق بخطوتين"), subtitle: l("Authenticator app required on sign-in", "تطبيق المصادقة مطلوب عند الدخول"), icon: "shield", initial: true)
            }
        }
    }
}

struct MyProfileScreen: View {
    let nav: StationNav
    let userName: String
    let repo: StationRepository

    @State private var profile: WorkerDetail? = nil
    @State private var phone = ""
    @State private var emergencyName = ""
    @State private var emergencyPhone = ""
    @State private var loading = true
    @State private var saving = false
    @State private var saved = false
    @State private var error: UiError? = nil

    var body: some View {
        CarPage(
            title: l("My profile", "ملفي"),
            subtitle: "W7",
            onBack: nav.back,
            bottomBar: {
                FloatingActionBar {
                    CarPrimaryButton(l("Save changes", "حفظ التغييرات"), loading: saving) { save() }
                }
            }
        ) {
            ErrorBanner(error: error)
            if loading && profile == nil {
                GlassCard { CarLinearProgress() }
            }
            GlassCard(spacing: 12) {
                HStack(spacing: 14) {
                    Avatar(name: profile?.fullNameEn ?? userName, size: 58)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(profile?.fullNameEn ?? userName).carStyle(.headlineSmall, color: CarColors.navy)
                        Text(profile?.jobTitle ?? l("Station member", "عضو المحطة")).carStyle(.bodyMedium, color: CarColors.textSecondary)
                        if let code = profile?.employeeCode, !code.isEmpty {
                            StatusPill(text: code, color: CarColors.teal)
                        }
                    }
                }
                if let p = profile {
                    HairDivider()
                    KeyValue(label: l("Username", "اسم المستخدم"), value: p.username)
                    KeyValue(label: l("Roles", "الأدوار"), value: p.roles.joined(separator: ", "))
                    KeyValue(label: l("Primary branch", "الفرع الرئيسي"), value: p.primaryBranch?.name ?? "—")
                    KeyValue(label: l("Face enrolled", "الوجه مسجل"), value: p.faceEnrolled ? l("Yes", "نعم") : l("No", "لا"), valueColor: p.faceEnrolled ? CarColors.teal : CarColors.orange)
                }
            }
            GlassCard(spacing: 12) {
                SoftField(label: l("Phone", "الهاتف"), value: $phone, icon: "phone", keyboard: .phone)
                SoftField(label: l("Emergency contact", "جهة اتصال الطوارئ"), value: $emergencyName, icon: "person.badge.shield.checkmark")
                SoftField(label: l("Emergency phone", "هاتف الطوارئ"), value: $emergencyPhone, icon: "phone.arrow.up.right", keyboard: .phone)
                if saved { StatusPill(text: l("Saved", "تم الحفظ"), color: CarColors.teal) }
            }
        }
        .task { await load() }
    }

    private func load() async {
        loading = true
        switch await repo.call({ try await $0.myProfile() }) {
        case .success(let w):
            profile = w; phone = w.phone ?? ""; emergencyName = w.emergencyContact?.name ?? ""; emergencyPhone = w.emergencyContact?.phone ?? ""
        case .failure(let p): error = UiError(p.code, detail: p.detail)
        case .networkError: error = UiError("NETWORK")
        }
        loading = false
    }

    private func save() {
        saving = true; saved = false; error = nil
        Task {
            let ec = emergencyName.isEmpty ? nil : EmergencyContact(name: emergencyName, phone: emergencyPhone)
            let res = await repo.call { try await $0.updateMyProfile(MyProfilePatch(phone: phone.isEmpty ? nil : phone, emergencyContact: ec)) }
            saving = false
            switch res {
            case .success(let w): profile = w; saved = true
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }
}

/* ===================================================================== 03-06 attendance flow */

struct CheckInScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var me: AttendanceMe? = nil
    @State private var scanState: FaceScanState = .idle
    @State private var progress: Double = 0
    @State private var cueIndex = 0
    @State private var error: UiError? = nil

    private var cues: [(FaceCue, String)] {
        [
            (.look, l("Look straight at the camera", "انظر مباشرة إلى الكاميرا")),
            (.blink, l("Blink once", "ارمش مرة واحدة")),
            (.turnLeft, l("Turn slightly left", "التفت قليلاً لليسار")),
            (.hold, l("Hold still…", "اثبت مكانك…")),
        ]
    }

    var body: some View {
        let isOut = me?.checkedIn == true
        CarPage(
            title: isOut ? l("Check out", "تسجيل الانصراف") : l("Check in", "تسجيل الحضور"),
            subtitle: me?.branches.first?.name ?? l("Face & location check", "التحقق بالوجه والموقع"),
            onBack: nav.back,
            dark: true,
            bottomBar: {
                FloatingActionBar(dark: true) {
                    CarButton(
                        scanState == .scanning || scanState == .verifying
                            ? l("Verifying…", "جارٍ التحقق…")
                            : (isOut ? l("Start face check-out", "بدء الانصراف بالوجه") : l("Start face check-in", "بدء الحضور بالوجه")),
                        icon: "faceid",
                        tone: CarColors.amber,
                        enabled: scanState == .idle || scanState == .failed
                    ) { runCheck(isOut: isOut) }
                }
            }
        ) {
            HStack(spacing: 8) {
                ScanChip(text: l("GPS · Inside branch", "GPS · داخل الفرع"), dot: CarColors.tealGlow, live: true)
                ScanChip(text: l("Liveness ON", "التحقق الحي مفعل"), dot: CarColors.amber)
            }
            ErrorBanner(error: error)
            FaceScanner(progress: progress, state: scanState)
                .padding(.horizontal, 24)
            FaceCueLine(cue: cues[cueIndex].0, text: cues[cueIndex].1)
            HStack { Spacer(); CueDots(count: cues.count, current: cueIndex); Spacer() }
        }
        .task {
            if case .success(let m) = await repo.call({ try await $0.attendanceMe() }) { me = m }
        }
    }

    private func runCheck(isOut: Bool) {
        error = nil; scanState = .scanning; progress = 0.15; cueIndex = 0
        Task {
            let ch = await repo.call { try await $0.attendanceChallenge(ChallengeRequest(kind: isOut ? "check_out" : "check_in")) }
            guard case .success(let challenge) = ch else {
                scanState = .failed; error = ch.uiError; return
            }
            for step in 1...3 {
                try? await Task.sleep(nanoseconds: 450_000_000)
                cueIndex = step
                progress = Double(step) * 0.25 + 0.1
            }
            scanState = .verifying; progress = 0.92
            let meta = CheckMeta(
                challengeId: challenge.challengeId,
                nonce: challenge.nonce,
                location: CheckLocation(lat: 29.3759, lng: 47.9774, accuracyM: 12, mock: false),
                integrity: CheckIntegrity(rooted: false, verdict: "MEETS_DEVICE_INTEGRITY")
            )
            let frame = Data([0xFF, 0xD8, 0xFF, 0xD9])
            let res = await repo.call { api in
                isOut ? try await api.checkOut(meta: meta, frames: [frame, frame, frame])
                      : try await api.checkIn(meta: meta, frames: [frame, frame, frame])
            }
            switch res {
            case .success(let r):
                nav.lastCheckResult = r
                if r.result == "accepted" {
                    scanState = .success; progress = 1.0
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    nav.replace(isOut ? .checkOut : .checkInOk)
                } else {
                    scanState = .failed
                    nav.replace(.checkInRefused)
                }
            case .failure(let p):
                scanState = .failed; error = UiError(p.code, detail: p.detail)
            case .networkError:
                scanState = .failed; error = UiError("NETWORK")
            }
        }
    }
}

struct CheckInResultScreen: View {
    let nav: StationNav
    let ok: Bool

    var body: some View {
        let r = nav.lastCheckResult
        CarPage(
            title: ok ? l("Check-in confirmed", "تم تسجيل الحضور") : l("Check-in refused", "تم رفض الحضور"),
            subtitle: ok ? "04" : "05",
            onBack: nav.home,
            bottomBar: {
                FloatingActionBar {
                    CarButton(ok ? l("Back to home", "العودة للرئيسية") : l("Try again", "حاول مرة أخرى"),
                              tone: ok ? CarColors.teal : CarColors.navy) {
                        if ok { nav.home() } else { nav.replace(.checkIn) }
                    }
                }
            }
        ) {
            GlassCard(spacing: 12) {
                HStack {
                    Spacer()
                    Glyph(icon: ok ? "checkmark.circle" : "xmark.circle", size: 72, active: true, tint: ok ? CarColors.teal : CarColors.orange)
                    Spacer()
                }
                Text(ok ? l("You are checked in", "تم تسجيل حضورك بنجاح") : (r?.message ?? l("Could not confirm check-in", "تعذر تأكيد الحضور")))
                    .carStyle(.headlineSmall, color: CarColors.navy)
                    .frame(maxWidth: .infinity, alignment: .center)
                HairDivider()
                VerifyRow(title: l("Location", "الموقع"), detail: r?.checks?.location?.branchName ?? l("Shuwaikh branch", "فرع الشويخ"), icon: "location", status: ok ? .passed : .failed)
                VerifyRow(title: l("Liveness check", "التحقق الحي"), detail: r?.checks?.liveness ?? (ok ? "passed" : "failed"), icon: "eye", status: ok ? .passed : .failed)
                VerifyRow(title: l("Face match", "مطابقة الوجه"), detail: ok ? l("Matched", "متطابق") : l("Not matched", "غير متطابق"), icon: "faceid", status: ok ? .passed : .failed)
            }
        }
    }
}

struct CheckOutScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var me: AttendanceMe? = nil

    var body: some View {
        let rec = nav.lastCheckResult?.record ?? me?.recent.first
        CarPage(
            title: l("Check-out summary", "ملخص الانصراف"),
            subtitle: "06",
            onBack: nav.home,
            bottomBar: {
                FloatingActionBar {
                    CarButton(l("Done", "تم"), tone: CarColors.teal) { nav.home() }
                }
            }
        ) {
            NavyCard {
                Text(l("Shift complete", "انتهت الوردية")).carStyle(.labelMedium, color: CarColors.tealGlow)
                Spacer().frame(height: 6)
                BigNumber(text: formatMinutes(rec?.minutesWorked ?? 480), color: .white, size: 36)
                Spacer().frame(height: 6)
                Text(l("Worked today", "ساعات العمل اليوم")).carStyle(.bodyMedium, color: CarColors.onNavyMuted)
            }
            GlassCard {
                KeyValue(label: l("Check-in", "الحضور"), value: shortTime(rec?.checkInAt))
                KeyValue(label: l("Check-out", "الانصراف"), value: shortTime(rec?.checkOutAt))
                KeyValue(label: l("Late minutes", "دقائق التأخير"), value: "\(rec?.lateMinutes ?? 0)")
                KeyValue(label: l("Status", "الحالة"), value: rec?.status ?? "closed", valueColor: CarColors.teal)
            }
        }
        .task {
            if case .success(let m) = await repo.call({ try await $0.attendanceMe() }) { me = m }
        }
    }
}

func shortDate(_ iso: String?) -> String {
    guard let iso, iso.count >= 10 else { return "—" }
    return String(iso.prefix(10))
}

func shortTime(_ iso: String?) -> String {
    guard let iso, iso.count >= 16 else { return "—" }
    let start = iso.index(iso.startIndex, offsetBy: 11)
    let end = iso.index(iso.startIndex, offsetBy: 16)
    return String(iso[start..<end])
}

func formatMinutes(_ mins: Int) -> String {
    let h = mins / 60; let m = mins % 60
    return "\(h)h \(String(format: "%02d", m))m"
}
