import SwiftUI
import UIKit

struct CameraControlRail: View {
    @Binding var part: FacePart
    @Binding var lightMode: LightMode
    @Binding var isOverallOn: Bool
    let swipe: PickerSwipe
    let edge: HorizontalEdge
    var nextLightMode: (LightMode) -> LightMode = { $0.next }
    var onLightTap: ((LightMode) -> Void)?
    var isOverallEnabled = true

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isLargerButtons) private var isLargerButtons
    @Environment(\.legibilityWeight) private var legibilityWeight

    private var size: CGFloat { LargerButtons.controlSize(isLarger: isLargerButtons, typeSize: typeSize) }

    private var pickerFont: UIFont {
        PickerMetrics.font(for: LargerButtons.typeSize(typeSize, isLarger: isLargerButtons),
                           isBold: legibilityWeight == .bold)
    }

    private var pickerThickness: CGFloat { PickerMetrics.height(size, font: pickerFont) }

    private var showsLightButton: Bool {
        #if APPCLIP
        return false
        #else
        return true
        #endif
    }

    var body: some View {
        VStack(spacing: MirrorLayoutConfig.railSpacing) {
            OverallViewButton(isOn: $isOverallOn, size: size)
                .disabled(!isOverallEnabled)
                .opacity(isOverallEnabled ? 1 : 0.5)
            Spacer()
            rotatedPicker
            Spacer()
            if showsLightButton {
                LightModeButton(mode: $lightMode, onChange: onLightTap, nextMode: nextLightMode, size: size)
                    .frame(height: size * 3, alignment: .bottom)
            }
        }
        .padding(.horizontal, MirrorLayoutConfig.railMargin)
        .padding(.vertical, MirrorLayoutConfig.railMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity,
               alignment: edge == .leading ? .leading : .trailing)
        .largerButtonsTypeSize(isLargerButtons)
    }

    private var rotatedPicker: some View {
        HorizontalPicker(items: FacePart.pickerCases, selection: $part, swipe: swipe,
                         width: MirrorLayoutConfig.railPickerLength,
                         padding: MirrorLayoutConfig.railPickerPadding,
                         height: size,
                         expandedHeight: MirrorLayoutConfig.railPickerExpandedHeight,
                         title: { $0.title.uppercased() })
            .frame(width: MirrorLayoutConfig.railPickerLength, height: pickerThickness)
            .rotationEffect(.degrees(-90))
            .frame(width: pickerThickness, height: MirrorLayoutConfig.railPickerLength)
    }
}

#Preview {
    @Previewable @State var part = FacePart.face
    @Previewable @State var mode: LightMode = .off
    @Previewable @State var isOverall = false
    ZStack {
        Color.gray.ignoresSafeArea()
        CameraControlRail(part: $part, lightMode: $mode, isOverallOn: $isOverall,
                          swipe: PickerSwipe(), edge: .trailing)
    }
}
