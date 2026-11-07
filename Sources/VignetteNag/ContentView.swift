import SwiftUI

struct ContentView: View {
    var body: some View {
        // .tabItem is the iOS 17 way; the newer Tab type needs iOS 18.
        TabView {
            VignetteTab()
                .tabItem {
                    Label("Vignette", systemImage: "car")
                }
            DebugTab()
                .tabItem {
                    Label("Debug", systemImage: "ladybug")
                }
        }
        // Ask for notification permission the first time the app opens on screen.
        .task {
            await AlarmService.shared.requestPermission()
        }
    }
}
