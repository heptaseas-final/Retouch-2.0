import SwiftUI

nonisolated enum MirrorLayout: Equatable, Sendable {
    case stacked
    case rail(edge: HorizontalEdge)

    static func resolve(size: CGSize, safeArea: EdgeInsets) -> MirrorLayout {
        guard size.width > size.height else { return .stacked }
        return .rail(edge: safeArea.trailing > safeArea.leading ? .trailing : .leading)
    }

    static func allowsLandscape(screenSize: CGSize) -> Bool {
        min(screenSize.width, screenSize.height) >= MirrorLayoutConfig.landscapeMinShortSide
    }

    var railEdge: HorizontalEdge? {
        guard case let .rail(edge) = self else { return nil }
        return edge
    }
}

nonisolated enum MirrorLayoutConfig {
    static let landscapeMinShortSide: CGFloat = 500
    static let railMargin: CGFloat = 16
    static let railSpacing: CGFloat = 16
    static let railPickerLength: CGFloat = 233
    static let railPickerPadding: CGFloat = 20
    static let railPickerExpandedHeight: CGFloat = 66
}
