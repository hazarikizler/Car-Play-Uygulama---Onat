import SwiftUI

@main
struct AmbientControlApp: App {
    @StateObject private var bluetooth = BluetoothController.shared

    var body: some Scene {
        WindowGroup {
            ContentView(bluetooth: bluetooth)
                .preferredColorScheme(.dark)
        }
    }
}
