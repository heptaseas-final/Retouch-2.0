import SwiftUI
import UIKit

struct CameraControlRail: View {
    @Binding var part: FacePart
    let swipe: PickerSwipe
    let edge: HorizontalEdge

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isLargerButtons) private var isLargerButtons
    @Environment(\.legibilityWeight) private var legibilityWeight

    private var thickness: CGFloat {
        PickerMetrics.height(LargerButtons.controlSize(isLarger: isLargerButtons, typeSize: typeSize), font: font)
    }

    private var font: UIFont {
        PickerMetrics.font(for: LargerButtons.typeSize(typeSize, isLarger: isLargerButtons),
                           isBold: legibilityWeight == .bold)
    }

    var body: some View {
        HorizontalPicker(items: FacePart.pickerCases, selection: $part, swipe: swipe,
                         width: MirrorLayoutConfig.railPickerLength,
                         padding: MirrorLayoutConfig.railPickerPadding,
                         height: LargerButtons.controlSize(isLarger: isLargerButtons, typeSize: typeSize),
                         expandedHeight: MirrorLayoutConfig.railPickerExpandedHeight,
                         title: { $0.title.uppercased() })
            .frame(width: MirrorLayoutConfig.railPickerLength, height: thickness)
            .rotationEffect(.degrees(90))
            .frame(width: thickness, height: MirrorLayoutConfig.railPickerLength)
            .padding(.horizontal, MirrorLayoutConfig.railMargin)
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: edge == .leading ? .leading : .trailing)
            .largerButtonsTypeSize(isLargerButtons)
    }
}

#Preview {
    @Previewable @State var part = FacePart.face
    ZStack {
        Color.gray.ignoresSafeArea()
        CameraControlRail(part: $part, swipe: PickerSwipe(), edge: .leading)
    }
}
