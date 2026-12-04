import SwiftUI

/* ========================================================================= 07 scan plate */

struct ScanPlateScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var code = "12"
    @State private var number = "34567"
    @State private var busy = false
    @State private var error: UiError? = nil

    var body: some View {
        let plateKey = "\(code.trimmingCharacters(in: .whitespaces))-\(number.trimmingCharacters(in: .whitespaces))"
        CarPage(
            title: l("Scan plate", "مسح اللوحة"),
            subtitle: "07",
            onBack: nav.back,
            dark: true,
            bottomBar: {
                FloatingActionBar(dark: true) {
                    CarPrimaryButton(l("Look up plate", "بحث عن اللوحة"), loading: busy, enabled: !code.isEmpty && !number.isEmpty) {
                        lookup(plateKey: plateKey, ranOn: "manual")
                    }
                    GhostButton(l("AI scan from camera", "مسح بالذكاء الاصطناعي"), icon: "camera.viewfinder", color: CarColors.tealGlow, fill: true) {
                        aiScan()
                    }
                }
            }
        ) {
            CameraViewfinder {
                VStack(spacing: 10) {
                    KuwaitPlate(code: code.isEmpty ? "12" : code, number: number.isEmpty ? "34567" : number, scale: 0.9)
                    Text(l("Align Kuwait plate inside frame", "ضع لوحة الكويت داخل الإطار"))
                        .carStyle(.labelMedium, color: CarColors.onNavyMuted)
                }
            }
            .frame(height: 220)

            ErrorBanner(error: error)

            GlassCard(spacing: 12) {
                Text(l("Or type plate manually", "أو اكتب اللوحة يدوياً")).carStyle(.titleMedium, color: CarColors.navy)
                HStack(spacing: 12) {
                    SoftField(label: l("Code (1-99)", "الرمز"), value: $code, keyboard: .number).frame(width: 110)
                    SoftField(label: l("Plate number", "رقم اللوحة"), value: $number, keyboard: .number)
                }
            }
        }
    }

    private func aiScan() {
        busy = true; error = nil
        Task {
            let jpeg = Data([0xFF, 0xD8, 0xFF, 0xD9])
            let res = await repo.call { try await $0.recognizePlate(jpeg: jpeg) }
            busy = false
            switch res {
            case .success(let r):
                if let pk = r.plateKey {
                    let parts = pk.split(separator: "-")
                    if parts.count == 2 { code = String(parts[0]); number = String(parts[1]) }
                    lookup(plateKey: pk, ranOn: "server", confidence: r.confidence)
                }
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }

    private func lookup(plateKey: String, ranOn: String, confidence: Double? = nil) {
        busy = true; error = nil
        Task {
            let req = PlateScanRequest(finalText: plateKey, ranOn: ranOn, predictedText: plateKey, confidence: confidence)
            let res = await repo.call { try await $0.plateScan(req) }
            busy = false
            switch res {
            case .success(let r):
                if let open = r.openOrder {
                    nav.openOrder(open.id, screen: .inProgress, replace: true)
                } else if let v = r.vehicle {
                    nav.openVehicle(v.id, screen: .returning, replace: true, scanId: r.scanId)
                } else {
                    nav.newCar(plate: r.plateKey, replace: true, scanId: r.scanId)
                }
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }
}

/* ============================================================================ 08 new car */

struct NewCarScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var make = ""
    @State private var model = ""
    @State private var year = "2024"
    @State private var color = ""
    @State private var mileage = ""
    @State private var customerName = ""
    @State private var phone = ""
    @State private var whatsapp = true
    @State private var saving = false
    @State private var error: UiError? = nil

    var body: some View {
        let plate = nav.plateKey ?? "12-00000"
        let parts = plate.split(separator: "-")
        let pCode = parts.first.map(String.init) ?? "12"
        let pNum = parts.dropFirst().first.map(String.init) ?? plate

        CarPage(
            title: l("New car", "سيارة جديدة"),
            subtitle: "08",
            onBack: nav.back,
            bottomBar: {
                FloatingActionBar {
                    CarPrimaryButton(l("Save & start order", "حفظ وبدء طلب"), loading: saving, enabled: !make.isEmpty && !customerName.isEmpty) {
                        save(plate: plate)
                    }
                }
            }
        ) {
            HStack { Spacer(); KuwaitPlate(code: pCode, number: pNum); Spacer() }
            ErrorBanner(error: error)
            GlassCard(spacing: 12) {
                SectionTitle(text: l("Vehicle", "السيارة"))
                SoftField(label: l("Make", "الماركة"), value: $make, icon: "car", placeholder: "Toyota")
                SoftField(label: l("Model", "الموديل"), value: $model, icon: "car.side", placeholder: "Land Cruiser")
                HStack(spacing: 12) {
                    SoftField(label: l("Year", "السنة"), value: $year, keyboard: .number)
                    SoftField(label: l("Color", "اللون"), value: $color, placeholder: "White")
                }
                SoftField(label: l("Mileage (km)", "عداد المسافة"), value: $mileage, icon: "speedometer", keyboard: .number)
            }
            GlassCard(spacing: 12) {
                SectionTitle(text: l("Customer", "العميل"))
                SoftField(label: l("Customer name", "اسم العميل"), value: $customerName, icon: "person")
                SoftField(label: l("Mobile (8 digits)", "الهاتف"), value: $phone, icon: "phone", keyboard: .phone)
                BoundToggleRow(title: l("WhatsApp receipts", "إيصالات واتساب"), subtitle: l("Customer agreed", "وافق العميل"), icon: "message", checked: whatsapp) {
                    whatsapp = $0
                }
            }
        }
    }

    private func save(plate: String) {
        saving = true; error = nil
        Task {
            let req = VehicleCreateRequest(
                plate: plate, make: make, model: model.isEmpty ? nil : model, year: Int(year),
                color: color.isEmpty ? nil : color, mileage: Int(mileage),
                newCustomer: CustomerInput(name: customerName, phone: phone.isEmpty ? nil : phone, whatsappOptIn: whatsapp)
            )
            let res = await repo.call { try await $0.createVehicle(req) }
            saving = false
            switch res {
            case .success(let v): nav.openVehicle(v.id, screen: .repairs, replace: true)
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }
}

/* ====================================================================== 09 returning car */

struct ReturningCarScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var vehicle: Vehicle? = nil
    @State private var history = VehicleHistory()
    @State private var loading = true

    var body: some View {
        CarPage(
            title: l("Returning car", "سيارة عائدة"),
            subtitle: "09",
            onBack: nav.back,
            bottomBar: {
                if let v = vehicle {
                    FloatingActionBar {
                        CarButton(l("Start new order", "بدء طلب جديد"), icon: "plus") {
                            nav.openVehicle(v.id, screen: .repairs, replace: true)
                        }
                    }
                }
            }
        ) {
            if loading && vehicle == nil { GlassCard { CarLinearProgress() } }
            if let v = vehicle {
                NavyCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(l("Welcome back", "أهلاً بعودتك")).carStyle(.labelMedium, color: CarColors.tealGlow)
                            Text(v.title).carStyle(.headlineSmall, color: .white)
                            Text(v.customer?.name ?? l("Walk-in customer", "عميل مباشر")).carStyle(.bodyMedium, color: CarColors.onNavyMuted)
                        }
                        Spacer()
                        KuwaitPlate(code: v.plateCode, number: v.plateNumber, scale: 0.55)
                    }
                }
                GlassCard {
                    KeyValue(label: l("Total visits", "إجمالي الزيارات"), value: "\(history.items.count)", strong: true)
                    KeyValue(label: l("Mileage", "العداد"), value: v.mileage.map { "\($0) km" } ?? "—")
                    if history.hasPendingFollowUp {
                        StatusPill(text: l("Pending follow-up item", "يوجد متابعة معلقة"), color: CarColors.orange)
                    }
                }
                if let cid = v.customer?.id {
                    GhostButton(l("Open customer & car map", "فتح العميل وخريطة السيارة"), icon: "car", fill: true) {
                        nav.openCustomer(cid, vehicle: v.id)
                    }
                }
                SectionTitle(text: l("Recent visits", "الزيارات الأخيرة"), action: l("All history", "كل السجل")) {
                    nav.openVehicle(v.id, screen: .history)
                }
                ForEach(history.items.prefix(3)) { visit in
                    GlassCard(padding: 14) {
                        CarRow(visit.number, subtitle: "\(shortDate(visit.openedAt)) · \(visit.services.joined(separator: ", "))", icon: "wrench.and.screwdriver") {
                            Text(money(visit.totalFils)).carStyle(.titleMedium, color: CarColors.navy)
                        }
                    }
                }
            }
        }
        .task {
            guard let vid = nav.vehicleId else { return }
            loading = true
            if case .success(let v) = await repo.call({ try await $0.vehicle(id: vid) }) { vehicle = v }
            if case .success(let h) = await repo.call({ try await $0.vehicleHistory(id: vid) }) { history = h }
            loading = false
        }
    }
}

/* ========================================================================= 10 car history */

struct HistoryScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var history = VehicleHistory()
    @State private var loading = true

    var body: some View {
        CarPage(title: l("Car history", "سجل السيارة"), subtitle: "10", onBack: nav.back) {
            if loading && history.items.isEmpty { GlassCard { CarLinearProgress() } }
            else if history.items.isEmpty { EmptyHint(text: l("No past visits recorded.", "لا توجد زيارات سابقة."), icon: "clock.arrow.circlepath") }
            else {
                ForEach(history.items) { v in
                    GlassCard(spacing: 8) {
                        HStack {
                            Text(v.number).carStyle(.titleMedium, color: CarColors.navy)
                            Spacer()
                            StatusPill(text: v.status, color: v.status == "closed" ? CarColors.teal : CarColors.orange)
                        }
                        Text(v.services.joined(separator: " · ")).carStyle(.bodyMedium, color: CarColors.navyInk)
                        KeyValue(label: shortDate(v.openedAt), value: money(v.totalFils), strong: true)
                    }
                }
            }
        }
        .task {
            guard let vid = nav.vehicleId else { return }
            loading = true
            if case .success(let h) = await repo.call({ try await $0.vehicleHistory(id: vid) }) { history = h }
            loading = false
        }
    }
}

/* ============================================================================ Cars tab */

struct CustomersScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var query = ""
    @State private var items: [CustomerSummary] = []
    @State private var loading = true

    var body: some View {
        CarPage(title: l("Cars & customers", "السيارات والعملاء"), subtitle: l("Search phone, plate or name", "ابحث بالهاتف أو اللوحة أو الاسم")) {
            SoftField(label: l("Search", "بحث"), value: $query, icon: "magnifyingglass", placeholder: l("99112233 or 12-34567", "99112233 أو 12-34567"))
                .onChange(of: query) { _, _ in Task { await search() } }
            if loading && items.isEmpty { GlassCard { CarLinearProgress() } }
            else if items.isEmpty { EmptyHint(text: l("No customers found.", "لا يوجد عملاء."), icon: "car") }
            else {
                GlassCard(padding: 8) {
                    ForEach(items) { c in
                        CarRow(
                            c.name,
                            subtitle: [c.phone, c.plates.joined(separator: " · ")].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "),
                            avatar: c.name,
                            onClick: { nav.openCustomer(c.id) }
                        )
                    }
                }
            }
        }
        .task { await search() }
    }

    private func search() async {
        loading = true
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if case .success(let res) = await repo.call({ try await $0.customers(q: q.isEmpty ? nil : q) }) {
            items = res.items
        }
        loading = false
    }
}

/* ==================================================================== 22 customer & car map */

private enum PartState {
    case ok, checked, repaired, replaced, attention

    var en: String {
        switch self { case .ok: "No record"; case .checked: "Checked"; case .repaired: "Repaired"; case .replaced: "Replaced"; case .attention: "Needs attention" }
    }
    var ar: String {
        switch self { case .ok: "لا يوجد سجل"; case .checked: "تم الفحص"; case .repaired: "تم الإصلاح"; case .replaced: "تم الاستبدال"; case .attention: "يحتاج متابعة" }
    }
    var color: Color {
        switch self { case .ok: CarColors.navy.opacity(0.06); case .checked: CarColors.tealGlow; case .repaired: CarColors.teal; case .replaced: CarColors.navy; case .attention: CarColors.orange }
    }
    static func of(_ outcome: String?) -> PartState {
        switch outcome { case "repaired": .repaired; case "replaced": .replaced; case "attention": .attention; case "checked": .checked; default: .ok }
    }
}

private struct CarZone: Identifiable, Hashable {
    let id: String; let en: String; let ar: String; let rect: CGRect
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: CarZone, rhs: CarZone) -> Bool { lhs.id == rhs.id }
}

private let carZones: [CarZone] = [
    CarZone(id: "fb", en: "Front bumper", ar: "الصدام الأمامي", rect: CGRect(x: 0.22, y: 0.02, width: 0.56, height: 0.07)),
    CarZone(id: "hood", en: "Hood", ar: "الكبوت", rect: CGRect(x: 0.24, y: 0.10, width: 0.52, height: 0.09)),
    CarZone(id: "eng", en: "Engine", ar: "المحرك", rect: CGRect(x: 0.24, y: 0.20, width: 0.52, height: 0.10)),
    CarZone(id: "wfl", en: "Front-left wheel", ar: "العجلة الأمامية اليسرى", rect: CGRect(x: 0.06, y: 0.14, width: 0.14, height: 0.14)),
    CarZone(id: "wfr", en: "Front-right wheel", ar: "العجلة الأمامية اليمنى", rect: CGRect(x: 0.80, y: 0.14, width: 0.14, height: 0.14)),
    CarZone(id: "dfl", en: "Front-left door", ar: "الباب الأمامي الأيسر", rect: CGRect(x: 0.19, y: 0.36, width: 0.09, height: 0.17)),
    CarZone(id: "drl", en: "Rear-left door", ar: "الباب الخلفي الأيسر", rect: CGRect(x: 0.19, y: 0.54, width: 0.09, height: 0.16)),
    CarZone(id: "roof", en: "Roof / cabin", ar: "السقف / المقصورة", rect: CGRect(x: 0.29, y: 0.34, width: 0.42, height: 0.38)),
    CarZone(id: "dfr", en: "Front-right door", ar: "الباب الأمامي الأيمن", rect: CGRect(x: 0.72, y: 0.36, width: 0.09, height: 0.17)),
    CarZone(id: "drr", en: "Rear-right door", ar: "الباب الخلفي الأيمن", rect: CGRect(x: 0.72, y: 0.54, width: 0.09, height: 0.16)),
    CarZone(id: "wrl", en: "Rear-left wheel", ar: "العجلة الخلفية اليسرى", rect: CGRect(x: 0.06, y: 0.70, width: 0.14, height: 0.14)),
    CarZone(id: "wrr", en: "Rear-right wheel", ar: "العجلة الخلفية اليمنى", rect: CGRect(x: 0.80, y: 0.70, width: 0.14, height: 0.14)),
    CarZone(id: "trunk", en: "Trunk", ar: "الشنطة", rect: CGRect(x: 0.25, y: 0.76, width: 0.50, height: 0.14)),
    CarZone(id: "rb", en: "Rear bumper", ar: "الصدام الخلفي", rect: CGRect(x: 0.22, y: 0.91, width: 0.56, height: 0.07)),
]

struct CustomerProfileScreen: View {
    let nav: StationNav
    let repo: StationRepository

    @State private var customer: CustomerDetail? = nil
    @State private var selectedVehicleIdx = 0
    @State private var partsMap = PartsMap()
    @State private var history = VehicleHistory()
    @State private var selectedZone = carZones[0]
    @State private var error: UiError? = nil

    var body: some View {
        let currentVehicle = customer?.vehicles.indices.contains(selectedVehicleIdx) == true ? customer?.vehicles[selectedVehicleIdx] : nil
        let statuses = Dictionary(uniqueKeysWithValues: partsMap.parts.map { ($0.part, $0) })

        CarPage(
            title: customer?.name ?? l("Customer", "العميل"),
            subtitle: customer?.createdAt.map { l("Customer since \(shortDate($0))", "عميل منذ \(shortDate($0))") },
            onBack: nav.back,
            bottomBar: {
                if let v = currentVehicle {
                    FloatingActionBar {
                        CarButton(l("Start new order", "بدء طلب جديد"), icon: "plus") {
                            nav.openVehicle(v.id, screen: .repairs)
                        }
                    }
                }
            }
        ) {
            ErrorBanner(error: error)
            if let c = customer {
                GlassCard(padding: 14, spacing: 8) {
                    HStack(spacing: 12) {
                        Avatar(name: c.name, size: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(c.phone ?? l("No mobile", "لا يوجد هاتف")).carStyle(.titleMedium, color: CarColors.navyInk)
                            Text(l("\(c.stats.visits) visits · \(money(c.stats.totalSpendFils))", "\(c.stats.visits) زيارة · \(money(c.stats.totalSpendFils))"))
                                .carStyle(.bodyMedium, color: CarColors.textSecondary)
                        }
                    }
                    if c.phone != nil {
                        BoundToggleRow(title: l("WhatsApp receipts", "إيصالات واتساب"), subtitle: l("Customer agreed", "وافق العميل"), icon: "message", checked: c.whatsappOptIn) { opt in
                            Task {
                                if case .success(let updated) = await repo.call({ try await $0.setConsent(id: c.id, ConsentRequest(whatsappOptIn: opt)) }) {
                                    customer?.whatsappOptIn = updated.whatsappOptIn
                                }
                            }
                        }
                    }
                }

                if c.vehicles.isEmpty {
                    EmptyHint(text: l("No cars for this customer.", "لا توجد سيارات لهذا العميل."), icon: "car")
                } else {
                    PillTabs(
                        options: c.vehicles.map { v in [v.model ?? v.make, "\(v.plateCode) / \(v.plateNumber)"].compactMap { $0 }.joined(separator: " · ") },
                        selected: selectedVehicleIdx
                    ) { idx in
                        selectedVehicleIdx = idx
                        Task { await loadVehicle(c.vehicles[idx].id) }
                    }
                }

                if let v = currentVehicle {
                    GlassCard(spacing: 8) {
                        HStack {
                            Text(l("Service map", "خريطة الخدمة")).carStyle(.titleMedium, color: CarColors.navyInk)
                            Spacer()
                            KuwaitPlate(code: v.plateCode, number: v.plateNumber, scale: 0.42)
                        }
                        CarMapView(selected: selectedZone, stateFor: { PartState.of(statuses[$0.id]?.lastOutcome) }) {
                            selectedZone = $0
                        }
                        HStack {
                            Spacer()
                            ForEach([PartState.repaired, .replaced, .attention], id: \.en) { st in
                                HStack(spacing: 6) {
                                    Dot(color: st.color)
                                    Text(l(st.en, st.ar)).carStyle(.labelMedium, color: CarColors.textSecondary)
                                }
                                Spacer()
                            }
                        }
                    }

                    let status = statuses[selectedZone.id]
                    let st = PartState.of(status?.lastOutcome)
                    GlassCard(padding: 14, spacing: 8) {
                        HStack {
                            Text(l(selectedZone.en, selectedZone.ar)).carStyle(.titleMedium, color: CarColors.navyInk)
                            Spacer()
                            StatusPill(text: l(st.en, st.ar), color: st == .ok ? CarColors.outline : st.color)
                        }
                        let events = status?.history ?? []
                        if events.isEmpty {
                            Text(l("Nothing recorded for this part yet.", "لا يوجد سجل لهذا الجزء بعد.")).carStyle(.bodyMedium, color: CarColors.textSecondary)
                        } else {
                            ForEach(Array(events.prefix(4).enumerated()), id: \.offset) { _, e in
                                let es = PartState.of(e.outcome)
                                let title = [e.service, e.note].compactMap { $0 }.joined(separator: " · ")
                                CarRow(title.isEmpty ? l(es.en, es.ar) : title,
                                       subtitle: [shortDate(e.at), e.worker, e.orderNumber].compactMap { $0 }.joined(separator: " · "),
                                       icon: "wrench.and.screwdriver")
                            }
                        }
                    }

                    SectionTitle(text: l("Visits", "الزيارات"), action: l("History", "السجل")) {
                        nav.openVehicle(v.id, screen: .history)
                    }
                    let visits = history.items.filter { $0.status != "cancelled" }
                    GlassCard {
                        KeyValue(label: l("Last visit", "آخر زيارة"), value: shortDate(visits.first?.openedAt))
                        KeyValue(label: l("Average bill", "متوسط الفاتورة"), value: visits.isEmpty ? "—" : money(visits.reduce(0) { $0 + $1.totalFils } / Int64(visits.count)))
                        KeyValue(label: l("Favourite service", "الخدمة المفضلة"), value: c.stats.favouriteService ?? "—")
                    }
                }
            }
        }
        .task {
            guard let cid = nav.customerId else { return }
            switch await repo.call({ try await $0.customer(id: cid) }) {
            case .success(let c):
                customer = c
                if let vid = nav.vehicleId, let idx = c.vehicles.firstIndex(where: { $0.id == vid }) { selectedVehicleIdx = idx }
                if let first = c.vehicles.indices.contains(selectedVehicleIdx) ? c.vehicles[selectedVehicleIdx] : c.vehicles.first {
                    await loadVehicle(first.id)
                }
            case .failure(let p): error = UiError(p.code, detail: p.detail)
            case .networkError: error = UiError("NETWORK")
            }
        }
    }

    private func loadVehicle(_ id: String) async {
        if case .success(let m) = await repo.call({ try await $0.partsMap(id: id) }) { partsMap = m }
        if case .success(let h) = await repo.call({ try await $0.vehicleHistory(id: id) }) { history = h }
    }
}

/// Top-view interactive car map with 14 tappable zones (identical to Android `CarMap`).
private struct CarMapView: View {
    let selected: CarZone
    let stateFor: (CarZone) -> PartState
    let onSelect: (CarZone) -> Void

    @State private var pulse = false

    var body: some View {
        ZStack {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    // Car body silhouette
                    RoundedRectangle(cornerRadius: w * 0.2, style: .continuous)
                        .fill(CarColors.navy.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: w * 0.2, style: .continuous).stroke(CarColors.navy.opacity(0.25), lineWidth: 1.5))
                        .frame(width: w * 0.64, height: h * 0.96)
                        .position(x: w * 0.5, y: h * 0.5)

                    ForEach(carZones) { z in
                        let st = stateFor(z)
                        let isSel = z == selected
                        let rect = CGRect(x: z.rect.minX * w, y: z.rect.minY * h, width: z.rect.width * w, height: z.rect.height * h)
                        let fill: Color = switch st {
                        case .ok: CarColors.navy.opacity(0.05)
                        case .attention: st.color.opacity(pulse ? 0.34 : 0.14)
                        default: st.color.opacity(0.22)
                        }
                        let stroke: Color = isSel ? CarColors.navy : (st == .ok ? CarColors.navy.opacity(0.12) : st.color.opacity(0.7))
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(fill)
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(stroke, lineWidth: isSel ? 2.5 : 1.2))
                            .frame(width: rect.width, height: rect.height)
                            .position(x: rect.midX, y: rect.midY)
                            .onTapGesture { onSelect(z) }
                    }
                }
            }
            .frame(width: 230, height: 380)
        }
        .frame(maxWidth: .infinity).frame(height: 380)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}
