import SwiftUI

struct CameraControlRail: View {
    @Binding var lightMode: LightMode
    @Binding var isOverallOn: Bool
    let edge: HorizontalEdge
    var nextLightMode: (LightMode) -> LightMode = { $0.next }
    var onLightTap: ((LightMode) -> Void)?
    var isOverallEnabled = true

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isLargerButtons) private var isLargerButtons

    private var size: CGFloat { LargerButtons.controlSize(isLarger: isLargerButtons, typeSize: typeSize) }

    private var showsLightButton: Bool {
        #if APPCLIP
        return false
        #else
        return true
        #endif
    }

    var body: some View {
        VStack(spacing: MirrorLayoutConfig.railSpacing) {
            if showsLightButton {
                LightModeButton(mode: $lightMode, onChange: onLightTap, nextMode: nextLightMode, size: size)
                    .frame(height: size * 3, alignment: .bottom)
            }
            OverallViewButton(isOn: $isOverallOn, size: size)
                .disabled(!isOverallEnabled)
                .opacity(isOverallEnabled ? 1 : 0.5)
        }
        .padding(.horizontal, MirrorLayoutConfig.railMargin)
        .padding(.bottom, MirrorLayoutConfig.railBottomInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity,
               alignment: edge == .leading ? .bottomLeading : .bottomTrailing)
        .largerButtonsTypeSize(isLargerButtons)
    }
}

#Preview {
    @Previewable @State var mode: LightMode = .on(.warm)
    @Previewable @State var isOverall = false
    ZStack {
        Color.gray.ignoresSafeArea()
        CameraControlRail(lightMode: $mode, isOverallOn: $isOverall, edge: .trailing)
    }
}
