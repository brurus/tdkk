import SwiftUI

@main
struct FishingWindowApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // iOS 27：iPad / Mac 窗口可调整大小，Liquid Glass 自动适配
        .windowResizability(.automatic)
    }
}
