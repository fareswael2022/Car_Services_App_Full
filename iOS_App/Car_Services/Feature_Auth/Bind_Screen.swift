import SwiftUI

/// S1 - bind this phone to a station once (mirrors Android `BindScreen`).
struct BindScreen: View {
    @State var viewModel: BindViewModel
    let onBound: () -> Void

    var body: some View {
        let lang = LanguageState.shared.language
        VStack(spacing: 0) {
            HStack {
                BrandMark()
                Spacer()
                LanguageToggle(language: lang) { viewModel.setLanguage($0.code) }
            }
            .padding(20)

            VStack(alignment: .leading, spacing: 8) {
                Glyph(icon: "qrcode.viewfinder", size: 64, dark: true, active: true)
                Spacer().frame(height: 12)
                Text(tr("bind_title")).carStyle(.displaySmall, color: CarColors.surface)
                Text(tr("bind_subtitle")).carStyle(.bodyMedium, color: CarColors.onNavyMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24).padding(.vertical, 32)

            Spacer()

            VStack(spacing: 16) {
                CarTextField(
                    value: Binding(get: { viewModel.stationCode }, set: { viewModel.onCodeChange($0) }),
                    label: tr("station_code"),
                    icon: "storefront"
                )
                if let err = authErrorText(viewModel.errorCode, arabic: lang == .arabic) {
                    Text(err).carStyle(.bodyMedium, color: CarColors.orangeDark)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                CarPrimaryButton(tr("continue"), loading: viewModel.loading) { viewModel.bind() }
                // Helpful demo hint pill
                Text(l("Demo stations: ALNOUR · SPEEDFIX · DELTA1", "محطات تجريبية: ALNOUR · SPEEDFIX · DELTA1"))
                    .carStyle(.labelMedium, color: CarColors.textSecondary)
                    .padding(.top, 2)
                Spacer().frame(height: 8)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous)
                    .fill(CarColors.background)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .paperBackground(dark: true)
        .onChange(of: viewModel.bound) { _, isBound in if isBound { onBound() } }
    }
}
