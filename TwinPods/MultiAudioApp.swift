import SwiftUI

@main
struct MultiAudioApp: App {
    @State private var isActive: Bool = false

    var body: some Scene {
        MenuBarExtra(
            "TwinPods",
            systemImage: isActive ? "shareplay" : "shareplay.slash"
        ) {
            ContentView(isActive: $isActive)
        }
        .menuBarExtraStyle(.window)
    }
}
