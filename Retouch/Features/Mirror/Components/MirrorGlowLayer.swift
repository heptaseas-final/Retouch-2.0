//
//  MirrorGlowLayer.swift
//  Retouch
//
//  Created by Davin P on 18/11/26.
//
import SwiftUI

struct MirrorGlowLayer: View {
    let viewModel: MirrorViewModel
    var splitLayout: MirrorSplitLayout = .single
    var usesOpenRingLight = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let whiteHex: UInt32 = 0xFFFFFF

    var body: some View {
        Group {
            if splitLayout.isSplit {
                GeometryReader { geo in
                    let frames = MirrorSplitFrames.resolve(
                        layout: splitLayout,
                        containerSize: geo.size,
                        divisionFrame: geo.hingeDivisionFrame
                    )

                    ZStack(alignment: .topLeading) {
                        if let fullFaceFrame = frames.fullFace {
                            Rectangle()
                                .fill(edgeColor)
                                .opacity(viewModel.glowOpacity)
                                .frame(width: fullFaceFrame.width, height: fullFaceFrame.height)
                                .offset(x: fullFaceFrame.minX, y: fullFaceFrame.minY)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }

                        SplitRingLightPanel(
                            size: frames.current.size,
                            progress: viewModel.glowProgress,
                            isOverall: viewModel.zoomTarget == .overall,
                            opacity: viewModel.glowOpacity,
                            color: edgeColor
                        )
                        .animation(GlowFrame.overallAnimation, value: viewModel.zoomTarget == .overall)
                        .offset(x: frames.current.minX, y: frames.current.minY)
                    }
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                    .animation(.snappy, value: splitLayout)
                    .transaction { if reduceMotion { $0.animation = nil } }
                }
            } else if usesOpenRingLight {
                OpenRingLightPanel(progress: viewModel.glowProgress, isOverall: viewModel.zoomTarget == .overall,
                                   opacity: viewModel.glowOpacity, color: edgeColor)
                    .animation(GlowFrame.overallAnimation, value: viewModel.zoomTarget == .overall)
            } else {
                RingLightPanels(progress: viewModel.glowProgress, isOverall: viewModel.zoomTarget == .overall,
                                opacity: viewModel.glowOpacity, color: edgeColor)
                    .animation(GlowFrame.overallAnimation, value: viewModel.zoomTarget == .overall)
            }
        }
        .ignoresSafeArea()
    }

    private static let autoEdgeColor: Color = {
        let c = LightingTuning.blend(whiteHex, LightingTuning.softBlue, LightingTuning.autoShiftStrength)
        return Color(red: c.r, green: c.g, blue: c.b)
    }()

    var edgeColor: Color {
        switch viewModel.filterColor {
        case .warm: LightColor.warm.color
        case .cool: LightColor.cool.color
        case .natural: LightColor.white.color
        case nil: Self.autoEdgeColor
        }
    }
}
