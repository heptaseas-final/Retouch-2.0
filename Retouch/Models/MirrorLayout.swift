import SwiftUI

nonisolated enum MirrorLayout: Equatable, Sendable {
    case stacked
    case rail(edge: HorizontalEdge)

    static func resolve(size: CGSize) -> MirrorLayout {
        size.width > size.height ? .rail(edge: .leading) : .stacked
    }

    static func allowsLandscape(screenSize: CGSize) -> Bool {
        min(screenSize.width, screenSize.height) >= MirrorLayoutConfig.landscapeMinShortSide
    }

    var railEdge: HorizontalEdge? {
        guard case let .rail(edge) = self else { return nil }
        return edge
    }

    static func usesOpenRail(size: CGSize, posture: MirrorHingePosture?) -> Bool {
        guard posture == .fullyOpen else { return false }
        return resolve(size: size).railEdge != nil
    }

    static func usesClosedPortraitBar(size: CGSize, sideInset: CGFloat) -> Bool {
        resolve(size: size) == .stacked && sideInset >= MirrorLayoutConfig.sideBarMinInset
    }
}

nonisolated enum MirrorLayoutConfig {
    static let landscapeMinShortSide: CGFloat = 450
    static let sideBarMinInset: CGFloat = 40
    static let railMargin: CGFloat = 16
    static let railSpacing: CGFloat = 16
    static let railPickerLength: CGFloat = 233
    static let railPickerPadding: CGFloat = 20
    static let railPickerExpandedHeight: CGFloat = 66
    static let landscapePickerBottomPadding: CGFloat = 8
}

nonisolated enum MirrorPane: Equatable, Sendable {
    case current
    case fullFace
}

nonisolated enum MirrorSplitLayout: Equatable, Sendable {
    case single
    case vertical(top: MirrorPane, bottom: MirrorPane)
    case horizontal(leading: MirrorPane, trailing: MirrorPane)

    static func resolve(isHalfOpen: Bool, isFullFaceSelected: Bool, size: CGSize) -> MirrorSplitLayout {
        guard isHalfOpen, !isFullFaceSelected else { return .single }
        if size.width > size.height {
            return .horizontal(leading: .fullFace, trailing: .current)
        }
        return .vertical(top: .current, bottom: .fullFace)
    }

    var isSplit: Bool {
        self != .single
    }
}

nonisolated struct MirrorSplitFrames: Equatable, Sendable {
    let current: CGRect
    let fullFace: CGRect?

    static func resolve(layout: MirrorSplitLayout, containerSize: CGSize, divisionFrame: CGRect? = nil) -> MirrorSplitFrames {
        let width = max(containerSize.width, 0)
        let height = max(containerSize.height, 0)
        let full = CGRect(x: 0, y: 0, width: width, height: height)

        switch layout {
        case .single:
            return MirrorSplitFrames(current: full, fullFace: nil)

        case let .vertical(top, _):
            let splitY: CGFloat
            if let divisionFrame, divisionFrame.midY > 0, divisionFrame.midY < height {
                splitY = divisionFrame.midY
            } else {
                splitY = height / 2
            }
            let topRect = CGRect(x: 0, y: 0, width: width, height: splitY)
            let bottomRect = CGRect(x: 0, y: splitY, width: width, height: max(height - splitY, 0))
            return top == .current
                ? MirrorSplitFrames(current: topRect, fullFace: bottomRect)
                : MirrorSplitFrames(current: bottomRect, fullFace: topRect)

        case let .horizontal(leading, _):
            let splitX: CGFloat
            if let divisionFrame, divisionFrame.midX > 0, divisionFrame.midX < width {
                splitX = divisionFrame.midX
            } else {
                splitX = width / 2
            }
            let leadingRect = CGRect(x: 0, y: 0, width: splitX, height: height)
            let trailingRect = CGRect(x: splitX, y: 0, width: max(width - splitX, 0), height: height)
            return leading == .current
                ? MirrorSplitFrames(current: leadingRect, fullFace: trailingRect)
                : MirrorSplitFrames(current: trailingRect, fullFace: leadingRect)
        }
    }
}

nonisolated enum MirrorHingePosture: Equatable, Sendable {
    case closed
    case halfOpen
    case fullyOpen

    var isHalfOpen: Bool { self == .halfOpen }
    var isInnerDisplay: Bool { self == .halfOpen || self == .fullyOpen }
}

extension GeometryProxy {
    /// Returns the active hinge division frame in this geometry proxy's coordinate space, if any.
    var hingeDivisionFrame: CGRect? {
        if #available(iOS 27.1, *) {
            let regions = reservedRegions(kind: .division)
            return regions.first(where: { $0.isActive })?.frame ?? regions.first?.frame
        }
        return nil
    }
}

extension View {
    @ViewBuilder
    func onHingePostureChange(_ action: @escaping (MirrorHingePosture?) -> Void) -> some View {
        if #available(iOS 27.1, *) {
            onHingeChange { _, newContext in
                action(newContext.hinge.map { hinge in
                    if hinge.status == .partiallyOpen { return MirrorHingePosture.halfOpen }
                    if hinge.status == .fullyOpen { return MirrorHingePosture.fullyOpen }
                    return MirrorHingePosture.closed
                })
            }
        } else {
            self
        }
    }
}
