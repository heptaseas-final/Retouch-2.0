import SwiftUI

struct MirrorView: View {
    @State var viewModel: MirrorViewModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var pickerSwipe = PickerSwipe()
    @State var lightDock: LightDock
    @Environment(\.isLargerButtons) var isLargerButtons
    @Environment(\.dynamicTypeSize) var typeSize
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State var lightDrag: CGSize = .zero
    @State var isDraggingLight = false
    @State var screenFrame: CGRect = .zero
    @State var dockSlotCenter: CGPoint = .zero
    @State var layout: MirrorLayout = .stacked
    @State private var viewSize: CGSize = .zero
    @State private var sideInset: CGFloat = 0
    @State private var hingePosture: MirrorHingePosture?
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
                ZoomableCameraPreview(viewModel: viewModel, announcesZoom: showsControls, splitLayout: splitLayout)
                    .accessibilityHidden(isClipPreviewing)
                MirrorGlowLayer(viewModel: viewModel, splitLayout: splitLayout,
                                usesOpenRingLight: hingePosture?.isInnerDisplay == true)
                cameraStateOverlay
                    .accessibilityHidden(isClipPreviewing || !hasStateOverlayContent)
                if showsControls, viewModel.cameraState != .failed {
                  if isStacked {
                      VStack(spacing: 12) {
                          Spacer()
                          controls
                              .transition(.opacity)
                      }
                      .ignoresSafeArea(.container, edges: isDuoClosedPortrait ? .horizontal : [])
                      .accessibilityHidden(isClipPreviewing)
                  }
                  sideLightButton
                      .accessibilityHidden(isClipPreviewing)
                  duoClosedSettings
                      .accessibilityHidden(isClipPreviewing)
                  controlRail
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
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
            viewSize = size
            layout = MirrorLayout.resolve(size: size)
        }
        .onGeometryChange(for: CGFloat.self) { max($0.safeAreaInsets.leading, $0.safeAreaInsets.trailing) } action: { sideInset = $0 }
        .onHingePostureChange { hingePosture = $0 }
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

    private var isStacked: Bool { layout == .stacked }

    private var isFullOpenLandscape: Bool {
        MirrorLayout.usesOpenRail(size: viewSize, posture: hingePosture)
    }

    var isDuoClosedPortrait: Bool {
        MirrorLayout.usesClosedPortraitBar(size: viewSize, sideInset: sideInset)
    }

    private var splitLayout: MirrorSplitLayout {
        MirrorSplitLayout.resolve(
            isHalfOpen: hingePosture?.isHalfOpen == true,
            isFullFaceSelected: viewModel.selectedPart == .smile,
            size: viewSize
        )
    }

    private var showsSettingsMenu: Bool {
        !isAppClip && showsControls && viewModel.permission != .denied && onReplayTutorial != nil
    }

    private var landscapePickerTrailingInset: CGFloat {
        showsSettingsMenu
            ? Self.sideMargin + lightButtonSize + 20
            : MirrorLayoutConfig.railMargin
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

    @ViewBuilder
    private var controlRail: some View {
        if let edge = layout.railEdge {
            if isFullOpenLandscape {
                CameraControlRailOpen(
                    part: Binding(get: { viewModel.selectedPart }, set: viewModel.select),
                    lightMode: Binding(get: { viewModel.lightMode }, set: viewModel.setLightMode),
                    isOverallOn: Binding(get: { viewModel.isOverallOn }, set: viewModel.setOverall),
                    swipe: pickerSwipe
                ) {
                    settingsMenu(size: lightButtonSize)
                }
            } else {
                landscapeBar
                CameraControlRail(part: Binding(get: { viewModel.selectedPart }, set: viewModel.select),
                                  swipe: pickerSwipe, edge: edge,
                                  splitLayout: splitLayout,
                                  trailingInset: landscapePickerTrailingInset)
            }
        }
    }

    @ViewBuilder
    private var duoClosedSettings: some View {
        if isDuoClosedPortrait {
            settingsMenu(size: lightButtonSize)
                .padding(.horizontal, Self.sideMargin)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
    }

    private var landscapeBar: some View {
        VStack {
            Spacer()
            HStack(spacing: 20) {
                OverallViewButton(isOn: Binding(get: { viewModel.isOverallOn }, set: viewModel.setOverall),
                                  size: lightButtonSize)
                if !isAppClip {
                    LightModeButton(mode: Binding(get: { viewModel.lightMode }, set: viewModel.setLightMode),
                                    size: lightButtonSize, axis: .horizontal)
                }
                Spacer()
                settingsMenu(size: lightButtonSize)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }

    static let sideMargin: CGFloat = 16
    private static let bannerTrailing: CGFloat = 82

    private func setLargerButtons(_ isOn: Bool) {
        withAnimation(.snappy) { viewModel.setLargerButtons(isOn) }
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
    
    @ViewBuilder
    private func settingsMenu(size: CGFloat = 44) -> some View {
        if !isAppClip, showsControls, viewModel.permission != .denied, let onReplayTutorial {
            SettingsMenu(isLargerButtons: Binding(get: { viewModel.isLargerButtons }, set: setLargerButtons),
                         lightPlacement: Binding(get: { lightDock.placement }, set: chooseLightPlacement),
                         showsLightPlacement: isStacked,
                         size: size,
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

    @ToolbarContentBuilder
    private var settingsToolbar: some ToolbarContent {
        if isStacked, !isDuoClosedPortrait {
            ToolbarItem(placement: .topBarTrailing) { settingsMenu() }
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
