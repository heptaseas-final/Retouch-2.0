import SwiftUI
import UIKit

struct CameraControlRail: View {
    @Binding var part: FacePart
    let swipe: PickerSwipe
    let edge: HorizontalEdge
    var splitLayout: MirrorSplitLayout = .single
    var trailingInset: CGFloat = MirrorLayoutConfig.railMargin

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isLargerButtons) private var isLargerButtons
    @Environment(\.legibilityWeight) private var legibilityWeight
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var isHingeClosed: Bool?

    private var controlHeight: CGFloat {
        LargerButtons.controlSize(isLarger: isLargerButtons, typeSize: typeSize)
    }

    private var thickness: CGFloat {
        PickerMetrics.height(controlHeight, font: font)
    }

    private var font: UIFont {
        PickerMetrics.font(for: LargerButtons.typeSize(typeSize, isLarger: isLargerButtons),
                           isBold: legibilityWeight == .bold)
    }

    var body: some View {
        GeometryReader { geo in
            if isClosedLandscape(height: geo.size.height) {
                verticalRail
            } else {
                horizontalRail(in: geo)
            }
        }
        .onHingeClosedChange { isHingeClosed = $0 }
        .largerButtonsTypeSize(isLargerButtons)
    }

    private func isClosedLandscape(height: CGFloat) -> Bool {
        guard !splitLayout.isSplit else { return false }
        return isHingeClosed ?? (verticalSizeClass == .compact || height < 550)
    }

    private var verticalRail: some View {
        HorizontalPicker(items: FacePart.pickerCases, selection: $part, swipe: swipe,
                         width: MirrorLayoutConfig.railPickerLength,
                         padding: MirrorLayoutConfig.railPickerPadding,
                         height: controlHeight,
                         expandedHeight: MirrorLayoutConfig.railPickerExpandedHeight,
                         title: { $0.title.uppercased() })
            .frame(width: MirrorLayoutConfig.railPickerLength, height: thickness)
            .rotationEffect(.degrees(90))
            .frame(width: thickness, height: MirrorLayoutConfig.railPickerLength)
            .padding(.horizontal, MirrorLayoutConfig.railMargin)
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: edge == .leading ? .leading : .trailing)
    }

    private func horizontalRail(in geo: GeometryProxy) -> some View {
        let frames = MirrorSplitFrames.resolve(
            layout: splitLayout,
            containerSize: geo.size,
            divisionFrame: geo.hingeDivisionFrame
        )
        let placement = pickerPlacement(in: geo.size, frames: frames)

        return HorizontalPicker(items: FacePart.pickerCases, selection: $part, swipe: swipe,
                                width: placement.width,
                                padding: MirrorLayoutConfig.railPickerPadding,
                                height: controlHeight,
                                expandedHeight: MirrorLayoutConfig.railPickerExpandedHeight,
                                title: { $0.title.uppercased() })
            .frame(width: placement.width, height: thickness)
            .position(x: placement.centerX,
                      y: geo.size.height - MirrorLayoutConfig.landscapePickerBottomPadding - thickness / 2)
            .animation(reduceMotion ? nil : .snappy, value: splitLayout)
    }

    private func pickerPlacement(in containerSize: CGSize, frames: MirrorSplitFrames) -> (width: CGFloat, centerX: CGFloat) {
        let maxX = max(containerSize.width - trailingInset, 0)
        if case .horizontal = splitLayout {
            let minX = frames.current.minX + MirrorLayoutConfig.railMargin
            let availableWidth = max(maxX - minX, 0)
            guard availableWidth > 0 else { return (0, maxX) }
            let width = min(MirrorLayoutConfig.railPickerLength, availableWidth)
            let half = width / 2
            let centerX = min(max(frames.current.midX, minX + half), maxX - half)
            return (width, centerX)
        }

        let minX = MirrorLayoutConfig.railMargin
        let availableWidth = max(maxX - minX, 0)
        let width = min(MirrorLayoutConfig.railPickerLength, availableWidth)
        return (width, maxX - width / 2)
    }
}

private extension View {
    @ViewBuilder
    func onHingeClosedChange(_ action: @escaping (Bool?) -> Void) -> some View {
        if #available(iOS 27.1, *) {
            onHingeChange { _, newContext in
                action(newContext.hinge.map { $0.status == .closed })
            }
        } else {
            self
        }
    }
}

#Preview {
    @Previewable @State var part = FacePart.face
    ZStack {
        Color.gray.ignoresSafeArea()
        CameraControlRail(part: $part, swipe: PickerSwipe(), edge: .leading)
    }
}
