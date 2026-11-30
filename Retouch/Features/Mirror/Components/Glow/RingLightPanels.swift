import SwiftUI

struct RingLightPanels: View {
    let progress: CGFloat
    let isOverall: Bool
    let opacity: Double
    let color: Color

    @State private var size: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GlowHoleShape(holeScale: GlowFrame.holeScale(in: size, progress: reduceMotion ? 1 : progress, isOverall: isOverall))
            .fill(color, style: FillStyle(eoFill: true))
            .transaction { if reduceMotion { $0.animation = nil } }
            .opacity(opacity)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

struct SplitRingLightPanel: View {
    let size: CGSize
    let progress: CGFloat
    let isOverall: Bool
    let opacity: Double
    let color: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let holeScale = GlowFrame.splitHoleScale(
            in: size,
            progress: reduceMotion ? 1 : progress,
            isOverall: isOverall
        )
        let blurRadius = GlowFrame.splitBlurRadius(in: size)
        let pad = blurRadius * 2

        ZStack {
            Rectangle()
                .fill(color)
            Capsule(style: .continuous)
                .frame(width: size.width * holeScale.width,
                       height: size.height * holeScale.height)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
        .frame(width: size.width + pad * 2, height: size.height + pad * 2)
        .blur(radius: blurRadius)
        .frame(width: size.width, height: size.height)
        .clipped()
        .transaction { if reduceMotion { $0.animation = nil } }
        .opacity(opacity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct OpenRingLightPanel: View {
    let progress: CGFloat
    let isOverall: Bool
    let opacity: Double
    let color: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let holeScale = GlowFrame.openHoleScale(
                in: size,
                progress: reduceMotion ? 1 : progress,
                isOverall: isOverall
            )
            let holeSize = CGSize(width: size.width * holeScale.width,
                                  height: size.height * holeScale.height)
            let cornerRadius = GlowFrame.openCornerRadius(in: holeSize)
            let blurRadius = GlowFrame.splitBlurRadius(in: size)
            let pad = blurRadius * 2

            ZStack {
                Rectangle()
                    .fill(color)
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .frame(width: holeSize.width, height: holeSize.height)
                    .blendMode(.destinationOut)
            }
            .compositingGroup()
            .frame(width: size.width + pad * 2, height: size.height + pad * 2)
            .blur(radius: blurRadius)
            .frame(width: size.width, height: size.height)
            .clipped()
            .transaction { if reduceMotion { $0.animation = nil } }
            .opacity(opacity)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
