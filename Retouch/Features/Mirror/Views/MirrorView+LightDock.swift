import SwiftUI

extension MirrorView {
    private static let dockZoneHeight: CGFloat = 120

    var lightButtonSize: CGFloat {
        LargerButtons.controlSize(isLarger: isLargerButtons, typeSize: typeSize)
    }

    @ViewBuilder
    var sideLightButton: some View {
        if layout == .stacked, case let .side(edge) = lightDock {
            GeometryReader { geo in
                let size = lightButtonSize
                let half = Self.sideMargin + size / 2
                LightModeButton(mode: Binding(get: { viewModel.lightMode }, set: viewModel.setLightMode), size: size,
                                onLiftDrag: liftDragChanged, onLiftEnd: liftEnded,
                                moveActions: moveActions(from: lightDock))
                    .frame(height: size * 3, alignment: .bottom)
                    .position(x: edge == .trailing ? geo.size.width - half : half,
                              y: geo.size.height / 2 - size)
                    .offset(lightDrag)
            }
            .transition(.identity)
        }
    }

    func moveActions(from current: LightDock) -> [(label: String, perform: () -> Void)] {
        let targets: [(dock: LightDock, name: String)] = [(.side(edge: .leading), "left"),
                                                          (.side(edge: .trailing), "right"), (.docked, "bottom")]
        return targets
            .filter { $0.dock != current }
            .map { target in ("Move to \(target.name)", { moveByVoiceOver(to: target.dock, named: target.name, from: current) }) }
    }

    private func moveByVoiceOver(to target: LightDock, named name: String, from current: LightDock) {
        move(to: target, from: center(of: current))
        announceLightMoved(to: target)
    }

    private func announceLightMoved(to dock: LightDock) {
        var announcement = AttributedString("Light button moved to \(dock.placement.rawValue)")
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }

    func chooseLightPlacement(_ placement: LightPlacement) {
        let target = LightDock(placement)
        guard target != lightDock else { return }
        move(to: target, from: center(of: lightDock))
        announceLightMoved(to: target)
    }

    private func sideCenter(_ edge: HorizontalEdge) -> CGPoint {
        let half = Self.sideMargin + lightButtonSize / 2
        return CGPoint(x: edge == .trailing ? screenFrame.maxX - half : screenFrame.minX + half, y: screenFrame.midY)
    }

    private func center(of dock: LightDock) -> CGPoint {
        switch dock {
        case .docked: dockSlotCenter
        case .side(let edge): sideCenter(edge)
        }
    }

    func liftDragChanged(_ translation: CGSize) {
        isDraggingLight = true
        lightDrag = translation
    }

    func liftEnded(_ translation: CGSize) {
        let start = center(of: lightDock)
        let drop = CGPoint(x: start.x + translation.width, y: start.y + translation.height)
        let draggedDown = translation.height > 60 && translation.height > abs(translation.width)
        let wantsDock = draggedDown || drop.y > screenFrame.maxY - Self.dockZoneHeight
        let target: LightDock = wantsDock
            ? .docked
            : .side(edge: drop.x < screenFrame.midX ? .leading : .trailing)
        move(to: target, from: drop)
        isDraggingLight = false
    }

    private func move(to target: LightDock, from drop: CGPoint) {
        let destination = center(of: target)
        lightDock = target
        viewModel.setLightPlacement(target.placement)
        guard !reduceMotion else { return lightDrag = .zero }
        lightDrag = CGSize(width: drop.x - destination.x, height: drop.y - destination.y)
        Task { @MainActor in
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { lightDrag = .zero }
        }
    }
}

enum LightDock: Equatable {
    case docked
    case side(edge: HorizontalEdge)

    init(_ placement: LightPlacement) {
        switch placement {
        case .bottom: self = .docked
        case .left: self = .side(edge: .leading)
        case .right: self = .side(edge: .trailing)
        }
    }

    var placement: LightPlacement {
        switch self {
        case .docked: .bottom
        case .side(.leading): .left
        case .side(.trailing): .right
        }
    }
}
