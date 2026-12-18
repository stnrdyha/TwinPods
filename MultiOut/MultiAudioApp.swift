import SwiftUI

@main
struct MultiAudioApp: App {
    var body: some Scene {
        MenuBarExtra("TwinPods", systemImage: "airpodspro") {
            ContentView()
        }
        .menuBarExtraStyle(.window)
    }
}
