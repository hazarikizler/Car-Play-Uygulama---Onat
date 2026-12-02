import SwiftUI

struct ContentView: View {
    @ObservedObject var bluetooth: BluetoothController

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    connectionCard
                    powerControls
                    colorControls
                    brightnessControls
                    if !bluetooth.lastCommand.isEmpty {
                        Text("Son komut  \(bluetooth.lastCommand)")
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(20)
            }
            .background(Color(red: 0.035, green: 0.045, blue: 0.07))
            .navigationTitle("Ambiyans")
            .toolbarTitleDisplayMode(.large)
        }
    }

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(bluetooth.isConnected ? "KontrolcÃ¼ baÄŸlÄ±" : "AraÃ§ kontrolcÃ¼sÃ¼", systemImage: bluetooth.isConnected ? "dot.radiowaves.left.and.right" : "car.side")
                .font(.headline)
            Text(bluetooth.status)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack {
                Button(bluetooth.isConnected ? "BaÄŸlÄ±" : "BaÄŸlan") {
                    bluetooth.scanAndConnect()
                }
                .buttonStyle(.borderedProminent)
                .disabled(bluetooth.isConnected)

                if bluetooth.isConnected {
                    Button("BaÄŸlantÄ±yÄ± kes") {
                        bluetooth.disconnect()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22))
    }

    private var powerControls: some View {
        controlSection("IÅŸÄ±k") {
            HStack(spacing: 12) {
                commandButton("AÃ§", symbol: "lightbulb.fill", command: .powerOn)
                commandButton("Kapat", symbol: "lightbulb", command: .powerOff)
            }
        }
    }

    private var colorControls: some View {
        controlSection("Renk") {
            HStack(spacing: 12) {
                commandButton("KÄ±rmÄ±zÄ±", symbol: "circle.fill", command: .red, tint: .red)
                commandButton("Mavi", symbol: "circle.fill", command: .blue, tint: .blue)
            }
        }
    }

    private var brightnessControls: some View {
        controlSection("ParlaklÄ±k") {
            HStack(spacing: 10) {
                commandButton("KapalÄ±", symbol: "sun.min", command: .brightnessOff)
                commandButton("Orta", symbol: "sun.max", command: .brightnessMedium)
                commandButton("En yÃ¼ksek", symbol: "sun.max.fill", command: .brightnessMaximum)
            }
        }
    }

    private func controlSection<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))
            content()
        }
    }

    private func commandButton(
        _ title: String,
        symbol: String,
        command: BluetoothController.Command,
        tint: Color = .white
    ) -> some View {
        Button {
            bluetooth.send(command)
        } label: {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 50)
                .foregroundStyle(tint)
        }
        .buttonStyle(.bordered)
        .disabled(!bluetooth.canWrite)
    }
}

