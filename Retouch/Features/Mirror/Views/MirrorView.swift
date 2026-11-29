import SwiftUI

struct MirrorView: View {
    @State private var viewModel: MirrorViewModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var pickerSwipe = PickerSwipe()
    @State private var lightDock: LightDock
    @Environment(\.isLargerButtons) private var isLargerButtons
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lightDrag: CGSize = .zero
    @State private var isDraggingLight = false
    @State private var screenFrame: CGRect = .zero
    @State private var dockSlotCenter: CGPoint = .zero
    @State private var isPickerFullWidth = false
    @State private var dockBeforeFullWidth: LightDock?
    private let showsControls: Bool
    private let onReplayTutorial: (() -> Void)?
    private let clipReview: ClipReviewViewModel?

    init(viewModel: MirrorViewModel, showsControls: Bool = true, clipReview: ClipReviewViewModel? = nil,
         onReplayTutorial: (() -> Void)? = nil) {
        _viewModel = State(initialValue: viewModel)
        _lightDock = State(initialValue: LightDock(viewModel.lightPlacement))
        self.showsControls = showsControls
        self.onReplayTutorial = onReplayTutorial
        self.clipReview = clipReview
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if viewModel.permission == .denied {
                CameraPermissionDeniedView(onOpenSettings: viewModel.openSettings)
            } else {
                ZoomableCameraPreview(viewModel: viewModel, announcesZoom: showsControls)
                    .accessibilityHidden(isClipPreviewing)
                MirrorGlowLayer(viewModel: viewModel)
                cameraStateOverlay
                    .accessibilityHidden(isClipPreviewing || !hasStateOverlayContent)
                if showsControls, viewModel.cameraState != .failed {
                  VStack(spacing: 12) {
                      Spacer()
                      controls
                          .transition(.opacity)
                  }
                  .accessibilityHidden(isClipPreviewing)
                  sideLightButton
                      .accessibilityHidden(isClipPreviewing)
                  if let clipReview { ClipPreviewLayer(viewModel: clipReview) }
                }
            }
        }
        .toolbar { settingsToolbar }
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbar(clipReview?.isPreviewing == true ? .hidden : .automatic, for: .navigationBar)
        .pickerSwipe(pickerSwipe, isEnabled: showsControls && viewModel.permission != .denied && viewModel.cameraState != .failed && !isDraggingLight)
        .sensoryFeedback(.impact(weight: .medium), trigger: lightDock)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { screenFrame = $0 }
        .animation(.easeInOut, value: showsControls)
        .task { await viewModel.start() }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: viewModel.refresh(startsCamera: clipReview?.isPreviewing != true)
            case .inactive: viewModel.pauseCamera()
            case .background: viewModel.stop()
            @unknown default: break
            }
        }
        .onChange(of: viewModel.cameraState) { old, new in
            viewModel.cameraStateDidChange(from: old, to: new)
            announceCameraState(new)
        }
        .task { await viewModel.monitorStatus() }
        .animation(.easeInOut, value: visibleStatus)
        .onChange(of: visibleStatus) { _, status in
            if let status { AccessibilityNotification.Announcement(status.message).post() }
        }
        .onChange(of: showsControls, initial: true) { _, isVisible in viewModel.setControlsVisible(isVisible) }
        .sheet(isPresented: Binding(get: { viewModel.isShortcutGuideVisible },
                                    set: { if !$0 { viewModel.closeShortcutGuide() } })) {
            ShortcutGuideSheet(onClose: viewModel.closeShortcutGuide)
        }
        .syncsGlowLevel(with: viewModel)
    }

    private var isClipPreviewing: Bool { clipReview?.isPreviewing == true }

    private func announceCameraState(_ state: CameraState) {
        switch state {
        case .failed: AccessibilityNotification.Announcement("Can't open the camera. Close other apps that use the camera, then try again.").post()
        default: break
        }
    }

    private var controls: some View {
        VStack {
            Spacer()
            if let clipReview { ClipReviewView(viewModel: clipReview) }
            CameraControls(
                part: Binding(get: { viewModel.selectedPart }, set: viewModel.select),
                lightMode: Binding(get: { viewModel.lightMode }, set: viewModel.setLightMode),
                swipe: pickerSwipe,
                isLightDocked: !isAppClip && lightDock == .docked,
                lightOffset: lightDock == .docked ? lightDrag : .zero,
                onLightLiftDrag: liftDragChanged,
                onLightLiftEnd: liftEnded,
                lightMoveActions: moveActions(from: .docked),
                onLightSlotCenter: { dockSlotCenter = $0 },
                isOverallOn: Binding(get: { viewModel.isOverallOn }, set: viewModel.setOverall),
                expandsPicker: true
            )
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var lightButtonSize: CGFloat {
        LargerButtons.controlSize(isLarger: isLargerButtons, typeSize: typeSize)
    }
    private static let sideMargin: CGFloat = 16
    private static let dockZoneHeight: CGFloat = 120
    private static let bannerTrailing: CGFloat = 82

    @ViewBuilder
    private var sideLightButton: some View {
        if case let .side(edge) = lightDock {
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

    private func moveActions(from current: LightDock) -> [(label: String, perform: () -> Void)] {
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

    private func chooseLightPlacement(_ placement: LightPlacement) {
        let target = LightDock(placement)
        guard target != lightDock else { return }
        move(to: target, from: center(of: lightDock))
        announceLightMoved(to: target)
    }

    private func setLargerButtons(_ isOn: Bool) {
        withAnimation(.snappy) { viewModel.setLargerButtons(isOn) }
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

    private func liftDragChanged(_ translation: CGSize) {
        isDraggingLight = true
        lightDrag = translation
    }

    private func liftEnded(_ translation: CGSize) {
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

    @ViewBuilder
    private var cameraStateOverlay: some View {
        if viewModel.cameraState == .failed {
            CameraFailedView(onRetry: viewModel.retryCamera)
        } else {
            VStack {
                if showsControls, let clipReview {
                    ClipSavedToast(viewModel: clipReview)
                        .padding(.horizontal, Self.sideMargin)
                }
                if let status = visibleStatus {
                    MirrorStatusBanner(status: status)
                        .padding(.horizontal, Self.sideMargin)
                        .transition(.opacity)
                }
                Spacer()
            }
            .padding(.top, 8)
        }
    }

    private var isAppClip: Bool {
        #if APPCLIP
        return true
        #else
        return false
        #endif
    }
    
    @ToolbarContentBuilder
    private var settingsToolbar: some ToolbarContent {
        if !isAppClip, showsControls, viewModel.permission != .denied, let onReplayTutorial {
            ToolbarItem(placement: .topBarTrailing) {
                SettingsMenu(isLargerButtons: Binding(get: { viewModel.isLargerButtons }, set: setLargerButtons),
                             lightPlacement: Binding(get: { lightDock.placement }, set: chooseLightPlacement),
                             onAddToLockScreen: { viewModel.showShortcutGuide(fromPrompt: false) }) {
                    viewModel.select(.face)
                    viewModel.setLightMode(.off)
                    onReplayTutorial()
                }
                .popover(isPresented: Binding(get: { viewModel.isShortcutPromptVisible },
                                              set: { if !$0 { viewModel.snoozeShortcutPrompt() } })) {
                    ShortcutPromptPopover(onShowGuide: { viewModel.showShortcutGuide(fromPrompt: true) },
                                          onDismissForever: viewModel.dismissShortcutPromptForever)
                        .onDisappear(perform: viewModel.shortcutPromptDidDisappear)
                }
            }
        }
    }
    
    private var visibleStatus: MirrorStatus? {
        guard let status = viewModel.status, showsControls || status == .cameraPaused else { return nil }
        return status
    }
    
    private var hasStateOverlayContent: Bool {
        viewModel.cameraState == .failed
            || visibleStatus != nil
            || (showsControls && clipReview?.notice == .saved)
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
