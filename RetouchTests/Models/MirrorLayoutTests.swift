import SwiftUI
import Testing
@testable import Retouch

struct MirrorLayoutTests {
    @Test func everyPortraitSizeStaysStacked() {
        let portraits = [CGSize(width: 393, height: 852), CGSize(width: 375, height: 667),
                         CGSize(width: 466, height: 678), CGSize(width: 600, height: 840)]
        for size in portraits {
            #expect(MirrorLayout.resolve(size: size) == .stacked)
        }
    }

    @Test func landscapeAlwaysPutsThePickerOnTheLeadingEdge() {
        let landscapes = [CGSize(width: 678, height: 466), CGSize(width: 840, height: 600),
                          CGSize(width: 956, height: 440)]
        for size in landscapes {
            #expect(MirrorLayout.resolve(size: size) == .rail(edge: .leading))
        }
    }

    @Test func squareCountsAsPortrait() {
        #expect(MirrorLayout.resolve(size: CGSize(width: 600, height: 600)) == .stacked)
    }

    @Test func zeroSizeStaysStacked() {
        #expect(MirrorLayout.resolve(size: .zero) == .stacked)
    }

    @Test func noCurrentIPhoneAllowsLandscape() {
        let phones = [CGSize(width: 440, height: 956), CGSize(width: 430, height: 932),
                      CGSize(width: 393, height: 852), CGSize(width: 375, height: 667)]
        for size in phones {
            #expect(!MirrorLayout.allowsLandscape(screenSize: size))
        }
    }

    @Test func duoOuterDisplayAllowsLandscape() {
        #expect(MirrorLayout.allowsLandscape(screenSize: CGSize(width: 678, height: 466)))
        #expect(MirrorLayout.allowsLandscape(screenSize: CGSize(width: 466, height: 678)))
    }

    @Test func landscapeThresholdSitsBetweenTheLargestIPhoneAndTheDuoOuterDisplay() {
        #expect(MirrorLayoutConfig.landscapeMinShortSide > 440)
        #expect(MirrorLayoutConfig.landscapeMinShortSide <= 466)
    }
}
