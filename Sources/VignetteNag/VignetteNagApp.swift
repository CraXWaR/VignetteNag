import SwiftUI

@main
struct VignetteNagApp: App {
    // Tells SwiftUI to create our AppDelegate and pass it the launch callbacks.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
