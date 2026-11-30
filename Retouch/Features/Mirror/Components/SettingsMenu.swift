import SwiftUI

struct SettingsMenu: View {
    @Binding var isLargerButtons: Bool
    @Binding var lightPlacement: LightPlacement
    var showsLightPlacement = true
    var size: CGFloat = 44
    let onAddToLockScreen: () -> Void
    let onReplayTutorial: () -> Void

    @State private var pendingLargerButtons: Bool?

    private let menuCloseDelay: Duration = .milliseconds(400)
    private let defaultSize: CGFloat = 44

    private var iconFont: Font {
        size == defaultSize ? .title3 : .system(size: (size - 8) * 0.45, weight: .semibold)
    }

    var body: some View {
        Menu {
            Button("Replay Tutorial", systemImage: "play.fill", action: onReplayTutorial)
            Button("Add to Lock Screen", systemImage: "lock.iphone", action: onAddToLockScreen)
            Section("Customize Settings") {
                Toggle("Larger Buttons", systemImage: "arrow.down.left.and.arrow.up.right", isOn: largerButtonsSelection)
            }
            if showsLightPlacement {
                Section("Light Button") {
                    ForEach(LightPlacement.allCases, id: \.self) { placement in
                        Toggle(placement.title, systemImage: placement.symbol, isOn: selection(placement))
                    }
                }
            }
        } label: {
            Label("Settings", systemImage: "gearshape.fill")
                .labelStyle(.iconOnly)
                .font(iconFont)
                .foregroundStyle(Color.appMagenta)
                .frame(width: size, height: size)
                .controlGlass()
                .lightOnGlassSystems()
        }
        .environment(\.colorScheme, .light)
        .tint(Color.appMagenta)
        .task(id: pendingLargerButtons) { await applyLargerButtonsAfterClose() }
    }

    private var largerButtonsSelection: Binding<Bool> {
        Binding(
            get: { pendingLargerButtons ?? isLargerButtons },
            set: { pendingLargerButtons = $0 }
        )
    }

    private func selection(_ placement: LightPlacement) -> Binding<Bool> {
        Binding(
            get: { lightPlacement == placement },
            set: { if $0 { lightPlacement = placement } }
        )
    }

    private func applyLargerButtonsAfterClose() async {
        guard let pending = pendingLargerButtons, (try? await Task.sleep(for: menuCloseDelay)) != nil else { return }
        isLargerButtons = pending
        pendingLargerButtons = nil
    }
}

#Preview {
    @Previewable @State var isLarger = true
    @Previewable @State var placement = LightPlacement.bottom
    ZStack(alignment: .topTrailing) {
        Color.gray.ignoresSafeArea()
        SettingsMenu(isLargerButtons: $isLarger, lightPlacement: $placement, onAddToLockScreen: {}) {}
            .padding()
    }
}
