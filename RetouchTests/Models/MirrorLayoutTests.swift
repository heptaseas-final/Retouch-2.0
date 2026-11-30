import SwiftUI
import Testing
@testable import Retouch

struct MirrorLayoutTests {
    private let noInsets = EdgeInsets()

    @Test func everyPortraitSizeStaysStacked() {
        let portraits = [CGSize(width: 393, height: 852), CGSize(width: 375, height: 667),
                         CGSize(width: 420, height: 600), CGSize(width: 600, height: 840)]
        for size in portraits {
            #expect(MirrorLayout.resolve(size: size, safeArea: noInsets) == .stacked)
        }
    }

    @Test func landscapeUsesRail() {
        #expect(MirrorLayout.resolve(size: CGSize(width: 840, height: 600), safeArea: noInsets).railEdge != nil)
    }

    @Test func railDefaultsToTrailingWhenInsetsMatch() {
        #expect(MirrorLayout.resolve(size: CGSize(width: 840, height: 600), safeArea: noInsets) == .rail(edge: .trailing))
    }

    @Test func railFollowsTheReservedEdge() {
        let leading = EdgeInsets(top: 0, leading: 64, bottom: 0, trailing: 0)
        let trailing = EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 64)
        let size = CGSize(width: 840, height: 600)
        #expect(MirrorLayout.resolve(size: size, safeArea: leading) == .rail(edge: .leading))
        #expect(MirrorLayout.resolve(size: size, safeArea: trailing) == .rail(edge: .trailing))
    }

    @Test func squareCountsAsPortrait() {
        #expect(MirrorLayout.resolve(size: CGSize(width: 600, height: 600), safeArea: noInsets) == .stacked)
    }

    @Test func zeroSizeStaysStacked() {
        #expect(MirrorLayout.resolve(size: .zero, safeArea: noInsets) == .stacked)
    }

    @Test func noCurrentIPhoneAllowsLandscape() {
        let phones = [CGSize(width: 440, height: 956), CGSize(width: 430, height: 932),
                      CGSize(width: 393, height: 852), CGSize(width: 375, height: 667)]
        for size in phones {
            #expect(!MirrorLayout.allowsLandscape(screenSize: size))
        }
    }

    @Test func duoSizedScreenAllowsLandscape() {
        #expect(MirrorLayout.allowsLandscape(screenSize: CGSize(width: 840, height: 600)))
        #expect(MirrorLayout.allowsLandscape(screenSize: CGSize(width: 600, height: 840)))
    }

    @Test func landscapeThresholdClearsTheLargestIPhone() {
        #expect(MirrorLayoutConfig.landscapeMinShortSide > 440)
    }
}
