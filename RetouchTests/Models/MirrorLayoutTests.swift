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

    @Test func openRailOnlyAppearsWhenFullyOpenAndLandscape() {
        let landscape = CGSize(width: 840, height: 600)
        let portrait = CGSize(width: 600, height: 840)
        #expect(MirrorLayout.usesOpenRail(size: landscape, posture: .fullyOpen))
        #expect(!MirrorLayout.usesOpenRail(size: portrait, posture: .fullyOpen))
        for posture in [MirrorHingePosture.closed, .halfOpen] {
            #expect(!MirrorLayout.usesOpenRail(size: landscape, posture: posture))
            #expect(!MirrorLayout.usesOpenRail(size: portrait, posture: posture))
        }
    }

    @Test func splitLayoutStaysSingleWhenNotHalfOpen() {
        #expect(MirrorSplitLayout.resolve(
            isHalfOpen: false,
            isFullFaceSelected: false,
            size: CGSize(width: 600, height: 840)
        ) == .single)
        #expect(MirrorSplitLayout.resolve(
            isHalfOpen: false,
            isFullFaceSelected: false,
            size: CGSize(width: 840, height: 600)
        ) == .single)
    }

    @Test func fullFaceSelectionOverridesHalfOpenSplit() {
        #expect(MirrorSplitLayout.resolve(
            isHalfOpen: true,
            isFullFaceSelected: true,
            size: CGSize(width: 600, height: 840)
        ) == .single)
        #expect(MirrorSplitLayout.resolve(
            isHalfOpen: true,
            isFullFaceSelected: true,
            size: CGSize(width: 840, height: 600)
        ) == .single)
    }

    @Test func halfOpenPortraitSplitsVerticallyWithCurrentOnTopAndFullFaceOnBottom() {
        let layout = MirrorSplitLayout.resolve(
            isHalfOpen: true,
            isFullFaceSelected: false,
            size: CGSize(width: 600, height: 840)
        )
        #expect(layout == .vertical(top: .current, bottom: .fullFace))
        #expect(layout.isSplit)
    }

    @Test func halfOpenLandscapeSplitsHorizontallyWithFullFaceLeadingAndCurrentTrailing() {
        let layout = MirrorSplitLayout.resolve(
            isHalfOpen: true,
            isFullFaceSelected: false,
            size: CGSize(width: 840, height: 600)
        )
        #expect(layout == .horizontal(leading: .fullFace, trailing: .current))
        #expect(layout.isSplit)
    }

    @Test func halfOpenSquareCountsAsPortraitVerticalSplit() {
        let layout = MirrorSplitLayout.resolve(
            isHalfOpen: true,
            isFullFaceSelected: false,
            size: CGSize(width: 600, height: 600)
        )
        #expect(layout == .vertical(top: .current, bottom: .fullFace))
    }

    @Test func splitFramesSingleUsesFullContainer() {
        let frames = MirrorSplitFrames.resolve(
            layout: .single,
            containerSize: CGSize(width: 840, height: 600)
        )
        #expect(frames.current == CGRect(x: 0, y: 0, width: 840, height: 600))
        #expect(frames.fullFace == nil)
    }

    @Test func splitFramesVerticalUsesHalvesByDefaultAndDivisionMidYWhenProvided() {
        let size = CGSize(width: 600, height: 840)
        let defaultFrames = MirrorSplitFrames.resolve(
            layout: .vertical(top: .current, bottom: .fullFace),
            containerSize: size
        )
        #expect(defaultFrames.current == CGRect(x: 0, y: 0, width: 600, height: 420))
        #expect(defaultFrames.fullFace == CGRect(x: 0, y: 420, width: 600, height: 420))

        let division = CGRect(x: 0, y: 390, width: 600, height: 20)
        let divisionFrames = MirrorSplitFrames.resolve(
            layout: .vertical(top: .current, bottom: .fullFace),
            containerSize: size,
            divisionFrame: division
        )
        #expect(divisionFrames.current == CGRect(x: 0, y: 0, width: 600, height: 400))
        #expect(divisionFrames.fullFace == CGRect(x: 0, y: 400, width: 600, height: 440))
    }

    @Test func splitFramesHorizontalUsesHalvesByDefaultAndDivisionMidXWhenProvided() {
        let size = CGSize(width: 840, height: 600)
        let defaultFrames = MirrorSplitFrames.resolve(
            layout: .horizontal(leading: .fullFace, trailing: .current),
            containerSize: size
        )
        #expect(defaultFrames.fullFace == CGRect(x: 0, y: 0, width: 420, height: 600))
        #expect(defaultFrames.current == CGRect(x: 420, y: 0, width: 420, height: 600))

        let division = CGRect(x: 390, y: 0, width: 20, height: 600)
        let divisionFrames = MirrorSplitFrames.resolve(
            layout: .horizontal(leading: .fullFace, trailing: .current),
            containerSize: size,
            divisionFrame: division
        )
        #expect(divisionFrames.fullFace == CGRect(x: 0, y: 0, width: 400, height: 600))
        #expect(divisionFrames.current == CGRect(x: 400, y: 0, width: 440, height: 600))
    }
}
