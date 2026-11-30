import UIKit

final class OrientationGate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        guard let size = window?.windowScene?.screen.bounds.size,
              MirrorLayout.allowsLandscape(screenSize: size) else { return .portrait }
        return [.portrait, .landscapeLeft, .landscapeRight]
    }
}
