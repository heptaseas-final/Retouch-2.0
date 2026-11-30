import SwiftUI

@main
struct RetouchApp: App {
    @State private var container = AppContainer()
    @UIApplicationDelegateAdaptor(OrientationGate.self) private var orientationGate

    var body: some Scene {
        WindowGroup {
            ContentView(mirrorViewModel: container.mirrorViewModel,
                        makeOnboardingSignals: container.makeOnboardingSignals,
                        analytics: container.analytics,
                        clipReviewViewModel: container.clipReviewViewModel)
        }
    }
}
