import SwiftUI

nonisolated enum MirrorLayout: Equatable, Sendable {
    case stacked
    case rail(edge: HorizontalEdge)

    static func resolve(size: CGSize, safeArea: EdgeInsets) -> MirrorLayout {
        guard size.height > 0, size.width / size.height >= MirrorLayoutConfig.railAspect else { return .stacked }
        return .rail(edge: safeArea.leading > safeArea.trailing ? .leading : .trailing)
    }

    var railEdge: HorizontalEdge? {
        guard case let .rail(edge) = self else { return nil }
        return edge
    }
}

nonisolated enum MirrorLayoutConfig {
    static let railAspect: CGFloat = 0.62
    static let railMargin: CGFloat = 16
    static let railSpacing: CGFloat = 16
    static let railBottomInset: CGFloat = 8
}
