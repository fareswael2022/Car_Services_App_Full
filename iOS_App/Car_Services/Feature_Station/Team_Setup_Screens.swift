import SwiftUI

/* ======================================================================== W1-W6 team */

struct WorkersScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var query = ""
    @State private var page = WorkerPage()
    @State private var loading = true

    var body: some View {
        CarPage(
            title: l("Workers", "العمال"),
            subtitle: "\(page.seats.used)/\(page.seats.limit.map(String.init) ?? "∞")",
            onBack: nav.back,
            actions: { GlassIconButton(icon: "person.badge.plus", description: l("Add worker", "إضافة عامل")) { nav.open(.w2) } }
        ) {
            SoftField(label: l("Search workers", "بحث في العمال"), value: $query, icon: "magnifyingglass")
                .onChange(of: query) { _, _ in Task { await load() } }
            if loading && page.items.isEmpty { GlassCard { CarLinearProgress() } }
            else {
                GlassCard(padding: 8) {
                    ForEach(page.items) { w in
                        CarRow(w.fullNameEn, subtitle: "\(w.jobTitle ?? w.roles.joined(separator: ", ")) · \(w.primaryBranch?.name ?? "")", avatar: w.fullNameEn, onClick: {
                            nav.openWorker(w.id, screen: .w3)
                        }) {
                            StatusPill(text: w.status, color: w.status == "active" ? CarColors.teal : CarColors.orange)
                        }
                    }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        loading = true
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if case .success(let p) = await repo.call({ try await $0.workers(q: q.isEmpty ? nil : q) }) { page = p }
        loading = false
    }
}

struct AddWorkerScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var nameEn = ""
    @State private var nameAr = ""
    @State private var phone = ""
    @State private var jobTitle = "Technician"
    @State private var branches: [Branch] = []
    @State private var branch: Branch? = nil
    @State private var saving = false
    @State private var created: WorkerCreated? = nil
    @State private var error: UiError? = nil

    var body: some View {
        CarPage(
            title: l("Add worker", "إضافة عامل"),
            subtitle: "W2",
            onBack: nav.back,
            bottomBar: {
                if created == nil {
                    FloatingActionBar {
                        CarPrimaryButton(l("Create worker", "إنشاء عامل"), loading: saving, enabled: !nameEn.isEmpty && !phone.isEmpty && branch != nil) {
                            create()
                        }
                    }
                }
            }
        ) {
            ErrorBanner(error: error)
            if let c = created {
                GlassCard(spacing: 10) {
                    StatusPill(text: l("Worker created", "تم إنشاء العامل"), color: CarColors.teal)
                    KeyValue(label: l("Username", "اسم المستخدم"), value: c.worker.username, strong: true)
                    KeyValue(label: l("Temporary password", "كلمة المرور المؤقتة"), value: c.temporaryPassword, strong: true, valueColor: CarColors.teal)
                    CarButton(l("Open worker profile", "فتح ملف العامل")) {
                        nav.replaceWorker(c.worker.id, screen: .w3)
                    }
                }
            } else {
                GlassCard(spacing: 12) {
                    SoftField(label: l("Full name (EN)", "الاسم بالإنجليزية"), value: $nameEn, icon: "person")
                    SoftField(label: l("Full name (AR)", "الاسم بالعربية"), value: $nameAr, icon: "person")
                    SoftField(label: l("Phone", "الهاتف"), value: $phone, icon: "phone", keyboard: .phone)
                    SoftField(label: l("Job title", "المسمى الوظيفي"), value: $jobTitle, icon: "briefcase")
                    if !branches.isEmpty {
                        CarDropdown(label: l("Primary branch", "الفرع الرئيسي"), options: branches, selected: branch, onSelect: { branch = $0 }, display: { $0.name }, icon: "building.2")
                    }
                }
            }
        }
        .task {
            if case .success(let b) = await repo.call({ try await $0.branches() }) {
                branches = b.items; branch = b.items.first
            }
        }
    }

    private func create() {
        guard let b = branch else { return }
        saving = true; error = nil
        Task {
            let req = WorkerCreateRequest(fullNameEn: nameEn, fullNameAr: nameAr.isEmpty ? nil : nameAr, phone: phone, jobTitle: jobTitle, branchIds: [b.id], primaryBranchId: b.id)
            let res = await repo.call { try await $0.createWorker(req) }
            saving = false
            switch res {
            case .success(let c): created = c
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }
}

struct WorkerProfileScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var worker: WorkerDetail? = nil

    var body: some View {
        CarPage(title: worker?.fullNameEn ?? l("Worker profile", "ملف العامل"), subtitle: worker?.employeeCode ?? "W3", onBack: nav.back) {
            if let w = worker {
                GlassCard(spacing: 8) {
                    HStack(spacing: 12) {
                        Avatar(name: w.fullNameEn, size: 54)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(w.fullNameEn).carStyle(.headlineSmall, color: CarColors.navy)
                            Text(w.jobTitle ?? w.roles.joined(separator: ", ")).carStyle(.bodyMedium, color: CarColors.textSecondary)
                        }
                        Spacer()
                        StatusPill(text: w.status, color: w.status == "active" ? CarColors.teal : CarColors.orange)
                    }
                    HairDivider()
                    KeyValue(label: l("Username", "اسم المستخدم"), value: w.username)
                    KeyValue(label: l("Phone", "الهاتف"), value: w.phone ?? "—")
                    KeyValue(label: l("Face enrolled", "الوجه مسجل"), value: w.faceEnrolled ? l("Yes", "نعم") : l("No", "لا"))
                }
                GlassCard(padding: 8) {
                    CarRow(l("Face enrollment", "تسجيل الوجه"), subtitle: "W4", icon: "faceid") { nav.openWorker(w.id, screen: .w4) }
                    CarRow(l("Account & security", "الحساب والأمان"), subtitle: "W5", icon: "person.badge.key") { nav.openWorker(w.id, screen: .w5) }
                    CarRow(l("Worker account & location", "حساب وموقع العامل"), subtitle: "19", icon: "map") { nav.openWorker(w.id, screen: .acc19) }
                    CarRow(l("Deactivate worker", "إيقاف عامل"), subtitle: "W6", icon: "nosign") { nav.openWorker(w.id, screen: .w6) }
                }
            } else {
                GlassCard { CarLinearProgress() }
            }
        }
        .task {
            guard let id = nav.workerId else { return }
            if case .success(let w) = await repo.call({ try await $0.worker(id: id) }) { worker = w }
        }
    }
}

struct FaceEnrollScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var status: FaceStatus? = nil
    @State private var scanState: FaceScanState = .idle
    @State private var progress: Double = 0

    var body: some View {
        CarPage(
            title: l("Face enrollment", "تسجيل الوجه"),
            subtitle: "W4",
            onBack: nav.back,
            bottomBar: {
                FloatingActionBar {
                    CarButton(scanState == .scanning ? l("Capturing…", "جارٍ الالتقاط…") : l("Enroll face now", "تسجيل الوجه الآن"), icon: "faceid", enabled: scanState != .scanning) {
                        enroll()
                    }
                }
            }
        ) {
            FaceScanner(progress: progress, state: scanState, light: true).padding(.horizontal, 28)
            if let st = status {
                GlassCard {
                    KeyValue(label: l("Enrolled", "مسجل"), value: st.enrolled ? l("Yes", "نعم") : l("No", "لا"), valueColor: st.enrolled ? CarColors.teal : CarColors.orange)
                    KeyValue(label: l("Model", "النموذج"), value: st.modelVersion ?? "—")
                }
            }
        }
        .task {
            guard let id = nav.workerId else { return }
            if case .success(let s) = await repo.call({ try await $0.faceStatus(id: id) }) { status = s }
        }
    }

    private func enroll() {
        guard let id = nav.workerId else { return }
        scanState = .scanning; progress = 0.25
        Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            progress = 0.75; scanState = .verifying
            let frame = Data([0xFF, 0xD8, 0xFF, 0xD9])
            let meta = FaceFramesMeta(consent: FaceConsent(accepted: true, textVersion: "face-v1"))
            if case .success(let s) = await repo.call({ try await $0.enrolFaceFrames(id: id, meta: meta, frames: [frame, frame, frame]) }) {
                status = s; progress = 1.0; scanState = .success
            } else {
                scanState = .failed
            }
        }
    }
}

struct AccountSecurityScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var devices: [WorkerDevice] = []
    @State private var tempPassword: String? = nil

    var body: some View {
        CarPage(title: l("Account & security", "الحساب والأمان"), subtitle: "W5", onBack: nav.back) {
            GlassCard(spacing: 10) {
                CarButton(l("Reset temporary password", "إعادة تعيين كلمة المرور"), icon: "key") {
                    guard let id = nav.workerId else { return }
                    Task {
                        if case .success(let t) = await repo.call({ try await $0.resetWorkerPassword(id: id) }) {
                            tempPassword = t.temporaryPassword
                        }
                    }
                }
                if let tp = tempPassword {
                    KeyValue(label: l("New temporary password", "كلمة المرور المؤقتة"), value: tp, strong: true, valueColor: CarColors.teal)
                }
            }
            SectionTitle(text: l("Bound devices", "الأجهزة المرتبطة"))
            GlassCard(padding: 8) {
                if devices.isEmpty {
                    EmptyHint(text: l("No devices bound.", "لا توجد أجهزة مرتبطة."), icon: "iphone")
                } else {
                    ForEach(devices) { d in
                        CarRow(d.model ?? d.platform, subtitle: d.appVersion ?? "", icon: "iphone") {
                            StatusPill(text: d.signedIn ? l("Active", "نشط") : l("Signed out", "خارج"), color: d.signedIn ? CarColors.teal : CarColors.outline)
                        }
                    }
                }
            }
        }
        .task {
            guard let id = nav.workerId else { return }
            if case .success(let d) = await repo.call({ try await $0.workerDevices(id: id) }) { devices = d }
        }
    }
}

struct DeactivateScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var reason = ""
    @State private var done = false

    var body: some View {
        CarPage(
            title: l("Deactivate worker", "إيقاف عامل"),
            subtitle: "W6",
            onBack: nav.back,
            bottomBar: {
                FloatingActionBar {
                    CarButton(l("Deactivate account", "إيقاف الحساب"), icon: "nosign", tone: CarColors.orange, enabled: !reason.isEmpty && !done) {
                        guard let id = nav.workerId else { return }
                        Task {
                            if case .success = await repo.call({ try await $0.deactivateWorker(id: id, DeactivateRequest(endDate: isoToday(), reason: reason)) }) {
                                done = true
                            }
                        }
                    }
                }
            }
        ) {
            GlassCard(spacing: 12) {
                Text(l("This immediately signs out the worker from all phones.", "سيتم تسجيل خروج العامل فوراً من جميع الهواتف.")).carStyle(.bodyMedium, color: CarColors.textSecondary)
                SoftField(label: l("Reason", "السبب"), value: $reason, icon: "note.text", singleLine: false)
                if done { StatusPill(text: l("Worker deactivated", "تم إيقاف العامل"), color: CarColors.orange) }
            }
        }
    }
}

/* ================================================================ S3, S4, 19, 20, 21, S12 */

struct SetupWizardScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var setup: SetupState? = nil
    @State private var phone = ""
    @State private var address = ""
    @State private var saved = false

    var body: some View {
        CarPage(
            title: l("Station setup", "إعداد المحطة"),
            subtitle: "S3",
            onBack: nav.back,
            bottomBar: {
                FloatingActionBar {
                    CarButton(l("Save station profile", "حفظ ملف المحطة"), tone: CarColors.teal) {
                        Task {
                            if case .success(let s) = await repo.call({ try await $0.saveStationProfile(StationProfile(phone: phone, address: address)) }) {
                                setup = s; saved = true
                            }
                        }
                    }
                }
            }
        ) {
            if let s = setup {
                GlassCard {
                    KeyValue(label: l("Station", "المحطة"), value: s.station.displayName, strong: true)
                    KeyValue(label: l("Code", "الكود"), value: s.station.code)
                    KeyValue(label: l("Currency", "العملة"), value: s.station.currency)
                    KeyValue(label: l("Time zone", "المنطقة الزمنية"), value: s.station.timeZone)
                }
                GlassCard(spacing: 12) {
                    SoftField(label: l("Phone", "الهاتف"), value: $phone, icon: "phone", keyboard: .phone)
                    SoftField(label: l("Address", "العنوان"), value: $address, icon: "mappin")
                    if saved { StatusPill(text: l("Saved", "تم الحفظ"), color: CarColors.teal) }
                }
            } else { GlassCard { CarLinearProgress() } }
        }
        .task {
            if case .success(let s) = await repo.call({ try await $0.setup() }) {
                setup = s; phone = s.profile.phone ?? ""; address = s.profile.address ?? ""
            }
        }
    }
}

struct BranchesScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var list = BranchList()

    var body: some View {
        CarPage(title: l("Branches & geofence", "الفروع والنطاق"), subtitle: "S4", onBack: nav.back) {
            ForEach(list.items) { b in
                GlassCard(spacing: 6) {
                    HStack {
                        Text(b.name).carStyle(.titleMedium, color: CarColors.navy)
                        Spacer()
                        StatusPill(text: b.isActive ? l("Active", "نشط") : l("Paused", "متوقف"), color: b.isActive ? CarColors.teal : CarColors.outline)
                    }
                    KeyValue(label: l("Address", "العنوان"), value: b.address ?? "—")
                    KeyValue(label: l("Workers", "العمال"), value: "\(b.workers)")
                    if let g = b.geofence {
                        KeyValue(label: l("Geofence", "النطاق"), value: String(format: "%.4f, %.4f · %dm", g.lat, g.lng, g.radiusM))
                    }
                }
            }
        }
        .task {
            if case .success(let b) = await repo.call({ try await $0.branches() }) { list = b }
        }
    }
}

struct WorkerAccountScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var branches: [Branch] = []
    var body: some View {
        CarPage(title: l("Worker account & location", "حساب وموقع العامل"), subtitle: "19", onBack: nav.back) {
            GlassCard(padding: 8) {
                ForEach(branches) { b in
                    ToggleRow(b.name, subtitle: b.address, icon: "building.2", initial: true)
                }
            }
        }
        .task { if case .success(let l) = await repo.call({ try await $0.branches() }) { branches = l.items } }
    }
}

struct ServicesScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var items: [ServiceItem] = []

    var body: some View {
        CarPage(title: l("Services & prices", "الخدمات والأسعار"), subtitle: "20", onBack: nav.back) {
            GlassCard(padding: 8) {
                ForEach(items) { s in
                    CarRow(isArabic ? (s.nameAr ?? s.nameEn) : s.nameEn, subtitle: "\(s.code) · \(s.durationMin) min", icon: "wrench.and.screwdriver") {
                        Text(s.priceFils.map(money) ?? "—").carStyle(.titleMedium, color: CarColors.navy)
                    }
                }
            }
        }
        .task { if case .success(let l) = await repo.call({ try await $0.services(includeRetired: true) }) { items = l } }
    }
}

struct TaxPermissionsScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var rates: [TaxRate] = []

    var body: some View {
        CarPage(title: l("Tax & permissions", "الضريبة والصلاحيات"), subtitle: "21", onBack: nav.back) {
            GlassCard(padding: 8) {
                ForEach(rates) { r in
                    KeyValue(label: r.taxCode.uppercased(), value: String(format: "%.1f%%", r.ratePct), strong: true)
                }
            }
            CarButton(l("Manage custom roles", "إدارة الأدوار المخصصة"), icon: "shield.lefthalf.filled") { nav.open(.roles) }
        }
        .task { if case .success(let r) = await repo.call({ try await $0.taxRates() }) { rates = r } }
    }
}

struct RolesScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var roles: [StationRole] = []

    var body: some View {
        CarPage(title: l("Custom roles", "أدوار مخصصة"), subtitle: "S12", onBack: nav.back) {
            ForEach(roles) { r in
                GlassCard(spacing: 6) {
                    HStack {
                        Text(r.name).carStyle(.titleMedium, color: CarColors.navy)
                        Spacer()
                        StatusPill(text: "\(r.users) \(l("users", "مستخدم"))", color: r.isSystem ? CarColors.navy : CarColors.teal)
                    }
                    Text("\(r.permissions.count) \(l("permissions", "صلاحية"))").carStyle(.bodyMedium, color: CarColors.textSecondary)
                }
            }
        }
        .task { if case .success(let r) = await repo.call({ try await $0.roles() }) { roles = r } }
    }
}
