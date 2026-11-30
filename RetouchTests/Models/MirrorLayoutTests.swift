import SwiftUI
import Testing
@testable import Retouch

struct MirrorLayoutTests {
    private let noInsets = EdgeInsets()

    @Test func tallPhoneStaysStacked() {
        #expect(MirrorLayout.resolve(size: CGSize(width: 393, height: 852), safeArea: noInsets) == .stacked)
        #expect(MirrorLayout.resolve(size: CGSize(width: 440, height: 956), safeArea: noInsets) == .stacked)
    }

    @Test func smallestSupportedPhoneStaysStacked() {
        #expect(MirrorLayout.resolve(size: CGSize(width: 375, height: 667), safeArea: noInsets) == .stacked)
    }

    @Test func wideShortDisplayUsesRail() {
        #expect(MirrorLayout.resolve(size: CGSize(width: 420, height: 600), safeArea: noInsets).railEdge != nil)
    }

    @Test func railDefaultsToTrailingWhenInsetsMatch() {
        #expect(MirrorLayout.resolve(size: CGSize(width: 420, height: 600), safeArea: noInsets) == .rail(edge: .trailing))
    }

    @Test func railFollowsTheReservedEdge() {
        let leading = EdgeInsets(top: 0, leading: 64, bottom: 0, trailing: 0)
        let trailing = EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 64)
        let size = CGSize(width: 420, height: 600)
        #expect(MirrorLayout.resolve(size: size, safeArea: leading) == .rail(edge: .leading))
        #expect(MirrorLayout.resolve(size: size, safeArea: trailing) == .rail(edge: .trailing))
    }

    @Test func zeroSizeStaysStacked() {
        #expect(MirrorLayout.resolve(size: .zero, safeArea: noInsets) == .stacked)
        #expect(MirrorLayout.resolve(size: CGSize(width: 0, height: 600), safeArea: noInsets) == .stacked)
    }

    @Test func thresholdIsClearOfEverySupportedPhone() {
        #expect(MirrorLayoutConfig.railAspect > 375.0 / 667.0)
    }
}
