import SwiftUI

struct ZoomableCameraPreview: View {
    let viewModel: MirrorViewModel
    var announcesZoom = true
    var splitLayout: MirrorSplitLayout = .single

    @State private var announcedTarget: ZoomTarget?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let announcementDelay: Duration = .milliseconds(800)

    var body: some View {
        GeometryReader { geo in
            let frames = MirrorSplitFrames.resolve(
                layout: splitLayout,
                containerSize: geo.size,
                divisionFrame: geo.hingeDivisionFrame
            )

            ZStack(alignment: .topLeading) {
                if let fullFaceFrame = frames.fullFace, let fullFaceRenderer = viewModel.fullFaceRenderer {
                    GlowMirrorPreview(
                        renderer: fullFaceRenderer,
                        zoom: ZoomState(scale: ZoomTuning.fullFaceZoom),
                        shrink: GlowFrame.previewShrink(
                            in: fullFaceFrame.size,
                            progress: viewModel.glowProgress,
                            isOverall: false
                        )
                    )
                    .frame(width: fullFaceFrame.width, height: fullFaceFrame.height)
                    .clipped()
                    .offset(x: fullFaceFrame.minX, y: fullFaceFrame.minY)
                    .transition(.opacity)
                }

                GlowMirrorPreview(
                    renderer: viewModel.renderer,
                    zoom: viewModel.zoomState,
                    shrink: GlowFrame.previewShrink(
                        in: frames.current.size,
                        progress: viewModel.glowProgress,
                        isOverall: viewModel.zoomTarget == .overall
                    )
                )
                .animation(GlowFrame.overallAnimation, value: viewModel.zoomTarget == .overall)
                .frame(width: frames.current.width, height: frames.current.height)
                .clipped()
                .offset(x: frames.current.minX, y: frames.current.minY)
                .onAppear { viewModel.setViewSize(frames.current.size) }
                .onChange(of: frames.current.size) { _, size in viewModel.setViewSize(size) }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .animation(.snappy, value: splitLayout)
            .transaction { if reduceMotion { $0.animation = nil } }
        }
        .ignoresSafeArea()
        .gesture(
            MagnifyGesture()
                .onChanged { viewModel.pinchChanged($0.magnification) }
                .onEnded { _ in viewModel.pinchEnded() }
        )
        .accessibilityElement()
        .accessibilityLabel("Mirror")
        .accessibilityValue(viewModel.zoomTarget.spokenName)
        .task(id: viewModel.zoomTarget) { await announceWhenStable(viewModel.zoomTarget) }
        .onChange(of: reduceMotion, initial: true) { _, isOn in viewModel.setReduceMotion(isOn) }
    }

    private func announceWhenStable(_ target: ZoomTarget) async {
        guard let previous = announcedTarget else {
            announcedTarget = target
            return
        }
        guard target != previous, (try? await Task.sleep(for: announcementDelay)) != nil else { return }
        announcedTarget = target
        guard announcesZoom else { return }
        AccessibilityNotification.Announcement(target.zoomAnnouncement).post()
    }
}
