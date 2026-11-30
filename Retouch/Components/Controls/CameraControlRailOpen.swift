import SwiftUI
import UIKit

struct CameraControlRailOpen<Settings: View>: View {
    @Binding var part: FacePart
    @Binding var lightMode: LightMode
    @Binding var isOverallOn: Bool
    let swipe: PickerSwipe
    var nextLightMode: (LightMode) -> LightMode = { $0.next }
    var onLightTap: ((LightMode) -> Void)?
    var isOverallEnabled = true
    @ViewBuilder var settings: () -> Settings

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isLargerButtons) private var isLargerButtons
    @Environment(\.legibilityWeight) private var legibilityWeight

    private var controlHeight: CGFloat {
        LargerButtons.controlSize(isLarger: isLargerButtons, typeSize: typeSize)
    }

    private var font: UIFont {
        PickerMetrics.font(for: LargerButtons.typeSize(typeSize, isLarger: isLargerButtons),
                           isBold: legibilityWeight == .bold)
    }

    private var thickness: CGFloat { PickerMetrics.height(controlHeight, font: font) }

    private var showsLightButton: Bool {
        #if APPCLIP
        return false
        #else
        return true
        #endif
    }

    var body: some View {
        VStack(spacing: MirrorLayoutConfig.railSpacing) {
            settings()
            OverallViewButton(isOn: $isOverallOn, size: controlHeight)
                .disabled(!isOverallEnabled)
                .opacity(isOverallEnabled ? 1 : 0.5)
            Spacer()
            rotatedPicker
            Spacer()
            if showsLightButton {
                LightModeButton(mode: $lightMode, onChange: onLightTap, nextMode: nextLightMode,
                                size: controlHeight)
            }
        }
        .padding(MirrorLayoutConfig.railMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        .largerButtonsTypeSize(isLargerButtons)
    }

    private var rotatedPicker: some View {
        HorizontalPicker(items: FacePart.pickerCases, selection: $part, swipe: swipe,
                         width: MirrorLayoutConfig.railPickerLength,
                         padding: MirrorLayoutConfig.railPickerPadding,
                         height: controlHeight,
                         expandedHeight: MirrorLayoutConfig.railPickerExpandedHeight,
                         title: { $0.title.uppercased() })
            .frame(width: MirrorLayoutConfig.railPickerLength, height: thickness)
            .rotationEffect(.degrees(-90))
            .frame(width: thickness, height: MirrorLayoutConfig.railPickerLength)
    }
}

#Preview {
    @Previewable @State var part = FacePart.face
    @Previewable @State var mode: LightMode = .off
    @Previewable @State var isOverall = false
    ZStack {
        Color.gray.ignoresSafeArea()
        CameraControlRailOpen(part: $part, lightMode: $mode, isOverallOn: $isOverall,
                              swipe: PickerSwipe()) { EmptyView() }
    }
}
