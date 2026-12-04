import SwiftUI

/* ================================================================ 25, 26, S5-S10 system */

struct ExcelScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var status: String? = nil

    var body: some View {
        CarPage(title: l("Excel import & export", "استيراد وتصدير Excel"), subtitle: "25", onBack: nav.back) {
            if let status { StatusPill(text: status, color: CarColors.teal) }
            GlassCard(padding: 8) {
                CarRow(l("Orders report (.xlsx)", "تقرير الطلبات"), icon: "tablecells") { runExport("orders") }
                CarRow(l("Customers list (.xlsx)", "قائمة العملاء"), icon: "person.2") { runExport("customers") }
                CarRow(l("Payments ledger (.xlsx)", "سجل المدفوعات"), icon: "banknote") { runExport("payments") }
                CarRow(l("Finance summary (.pdf)", "ملخص المالية"), icon: "doc.richtext") { runPdf() }
            }
        }
    }

    private func runExport(_ dataset: String) {
        Task {
            if case .success(let data) = await repo.call({ try await $0.export(dataset: dataset) }) {
                status = l("Exported \(dataset) (\(data.count) bytes)", "تم التصدير (\(data.count) بايت)")
            }
        }
    }

    private func runPdf() {
        Task {
            if case .success(let data) = await repo.call({ try await $0.financePdf() }) {
                status = l("Finance PDF ready (\(data.count) bytes)", "ملف PDF جاهز (\(data.count) بايت)")
            }
        }
    }
}

struct ActivityScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var cat = 0
    @State private var items: [AuditEntry] = []
    private let cats: [String?] = [nil, "money", "team", "sign_ins", "settings"]

    var body: some View {
        CarPage(title: l("Activity log", "سجل النشاط"), subtitle: "26", onBack: nav.back) {
            PillTabs(options: [l("All", "الكل"), l("Money", "المال"), l("Team", "الفريق"), l("Sign-ins", "الدخول"), l("Settings", "الإعدادات")], selected: cat) { i in
                cat = i; Task { await load() }
            }
            GlassCard(padding: 8) {
                ForEach(items) { e in
                    CarRow(e.action, subtitle: "\(e.actorName ?? "System") · \(shortDate(e.at)) \(shortTime(e.at))", icon: "clock.arrow.circlepath")
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        if case .success(let p) = await repo.call({ try await $0.audit(category: cats[cat]) }) { items = p.items }
    }
}

struct NotificationsScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var page = NotificationPage()

    var body: some View {
        CarPage(
            title: l("Notifications", "الإشعارات"),
            subtitle: "\(page.unread) \(l("unread", "غير مقروء"))",
            onBack: nav.back,
            actions: {
                GlassIconButton(icon: "checkmark.circle", description: l("Mark all read", "تحديد الكل كمقروء")) {
                    Task {
                        _ = await repo.call { try await $0.markRead(ReadRequest(all: true)) }
                        await load()
                    }
                }
            }
        ) {
            if page.items.isEmpty {
                EmptyHint(text: l("All caught up.", "لا توجد إشعارات جديدة."), icon: "bell")
            } else {
                GlassCard(padding: 8) {
                    ForEach(page.items) { n in
                        CarRow(isArabic ? n.titleAr : n.titleEn, subtitle: "\(shortDate(n.createdAt)) \(shortTime(n.createdAt))", icon: "bell") {
                            if n.readAt == nil { Dot(color: CarColors.teal) }
                        }
                    }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        if case .success(let p) = await repo.call({ try await $0.notifications() }) { page = p }
    }
}

struct SettingsScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var settings = StationSettings()

    var body: some View {
        CarPage(title: l("Settings", "الإعدادات"), subtitle: "S6", onBack: nav.back) {
            GlassCard(padding: 8) {
                BoundToggleRow(title: l("Show logo on receipts", "إظهار الشعار في الإيصال"), icon: "doc.text", checked: settings.receiptLogo) { v in
                    patch(SettingsPatch(receiptLogo: v))
                }
                BoundToggleRow(title: l("Ask customer rating", "طلب تقييم العميل"), icon: "star", checked: settings.askRating) { v in
                    patch(SettingsPatch(askRating: v))
                }
            }
            GlassCard {
                KeyValue(label: "WhatsApp", value: settings.whatsapp.configured ? l("Connected", "متصل") : l("Not configured", "غير مهيأ"))
                KeyValue(label: "KNET", value: settings.knet.mode)
            }
        }
        .task { if case .success(let s) = await repo.call({ try await $0.stationSettings() }) { settings = s } }
    }

    private func patch(_ p: SettingsPatch) {
        Task { if case .success(let s) = await repo.call({ try await $0.updateStationSettings(p) }) { settings = s } }
    }
}

struct PlanScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var plan: StationPlan? = nil

    var body: some View {
        CarPage(title: l("Plan & usage", "الباقة والاستخدام"), subtitle: "S7", onBack: nav.back) {
            if let p = plan {
                NavyCard {
                    Text(p.status.uppercased()).carStyle(.labelMedium, color: CarColors.tealGlow)
                    Text(p.plan.name).carStyle(.displaySmall, color: .white)
                    Text("\(String(format: "%.0f", p.plan.priceMonthly)) \(p.plan.currency) / \(l("month", "شهر"))")
                        .carStyle(.bodyMedium, color: CarColors.onNavyMuted)
                }
                GlassCard(spacing: 12) {
                    UsageRow(title: l("Workers", "العمال"), u: p.usage.workers)
                    UsageRow(title: l("Branches", "الفروع"), u: p.usage.branches)
                    UsageRow(title: l("Plate scans this month", "مسح اللوحات هذا الشهر"), u: p.usage.plateScansThisMonth)
                }
            } else { GlassCard { CarLinearProgress() } }
        }
        .task { if case .success(let p) = await repo.call({ try await $0.stationPlan() }) { plan = p } }
    }
}

private struct UsageRow: View {
    let title: String; let u: UsageCount
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            KeyValue(label: title, value: "\(u.used) / \(u.limit.map(String.init) ?? "∞")")
            MeterBar(progress: u.limit.map { $0 > 0 ? Double(u.used) / Double($0) : 0 } ?? 0.25)
        }
    }
}

struct AiScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var consent = AiConsent()

    var body: some View {
        CarPage(title: l("Station AI", "ذكاء المحطة"), subtitle: "S8", onBack: nav.back) {
            GlassCard(spacing: 10) {
                BoundToggleRow(title: l("Help improve plate recognition", "المساهمة في تحسين قراءة اللوحات"), subtitle: l("Share anonymized plate crops", "مشاركة صور لوحات مجهولة المصدر"), icon: "sparkles", checked: consent.plateTraining) { on in
                    Task {
                        if case .success(let c) = await repo.call({ try await $0.setAiConsent(AiConsentRequest(plateTraining: on)) }) {
                            consent = c
                        }
                    }
                }
            }
        }
        .task { if case .success(let c) = await repo.call({ try await $0.aiConsent() }) { consent = c } }
    }
}

struct SupportScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var access = SupportAccess()

    var body: some View {
        CarPage(title: l("Support access", "وصول الدعم"), subtitle: "S9", onBack: nav.back) {
            GlassCard(spacing: 12) {
                if let active = access.active {
                    StatusPill(text: l("Support access active", "وصول الدعم مفعل"), color: CarColors.orange)
                    KeyValue(label: l("Expires", "ينتهي"), value: shortTime(active.expiresAt))
                    CarButton(l("Revoke now", "إلغاء الوصول الآن"), tone: CarColors.orange) {
                        Task { if case .success(let a) = await repo.call({ try await $0.revokeSupport() }) { access = a } }
                    }
                } else {
                    Text(l("Grant temporary read-only access to GarageOS support.", "امنح وصولاً مؤقتاً للقراءة فقط لفريق دعم GarageOS."))
                        .carStyle(.bodyMedium, color: CarColors.textSecondary)
                    CarButton(l("Grant 60 min read-only", "منح ٦٠ دقيقة للقراءة فقط"), icon: "headphones") {
                        Task { if case .success(let a) = await repo.call({ try await $0.grantSupport(SupportGrantRequest(minutes: 60, readOnly: true, includeMoney: false)) }) { access = a } }
                    }
                }
            }
        }
        .task { if case .success(let a) = await repo.call({ try await $0.supportAccess() }) { access = a } }
    }
}

struct OfflineScreen: View {
    let nav: StationNav
    let repo: StationRepository
    @State private var queue = OfflineQueue.shared
    @State private var flushing = false

    var body: some View {
        CarPage(
            title: l("Offline & sync", "العمل دون اتصال"),
            subtitle: "S10",
            onBack: nav.back,
            bottomBar: {
                FloatingActionBar {
                    CarPrimaryButton(l("Sync now", "مزامنة الآن"), loading: flushing) {
                        flushing = true
                        Task { _ = await queue.flush(repo: repo); flushing = false }
                    }
                }
            }
        ) {
            if queue.items.isEmpty {
                EmptyHint(text: l("Everything is synced.", "كل شيء متزامن."), icon: "checkmark.icloud")
            } else {
                GlassCard(padding: 8) {
                    ForEach(queue.items) { a in
                        CarRow(a.label, subtitle: a.failed ?? l("Waiting to send", "في انتظار الإرسال"), icon: "icloud.and.arrow.up")
                    }
                }
            }
        }
    }
}
