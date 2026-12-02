import SwiftUI

@main
struct AmbientControlApp: App {
    @StateObject private var bluetooth = BluetoothController()

    var body: some Scene {
        WindowGroup {
            ContentView(bluetooth: bluetooth)
                .preferredColorScheme(.dark)
        }
    }
}
