import SwiftUI

private enum AmbientStyle {
    static let background = Color(red: 0.025, green: 0.035, blue: 0.065)
    static let panel = Color(red: 0.075, green: 0.095, blue: 0.14)
    static let panelHighlight = Color(red: 0.12, green: 0.15, blue: 0.21)
    static let cyan = Color(red: 0.30, green: 0.79, blue: 1.0)
    static let muted = Color(red: 0.56, green: 0.62, blue: 0.72)
}

struct ContentView: View {
    @ObservedObject var bluetooth: BluetoothController

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientStyle.background
                    .ignoresSafeArea()

                Circle()
                    .fill(AmbientStyle.cyan.opacity(0.13))
                    .frame(width: 250, height: 250)
                    .blur(radius: 100)
                    .offset(x: 145, y: -310)
                    .accessibilityHidden(true)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                        connectionCard
                        lightingCard
                        colorSection
                        brightnessSection
                        footer
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 30)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [AmbientStyle.cyan.opacity(0.28), Color.white.opacity(0.07)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "car.side.fill")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(AmbientStyle.cyan)
            }
            .frame(width: 52, height: 52)
            .overlay {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .strokeBorder(.white.opacity(0.10), lineWidth: 1)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("PEUGEOT 308")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(2.1)
                    .foregroundStyle(AmbientStyle.cyan)
                Text("Ambiyans kontrolü")
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var connectionCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill((bluetooth.canWrite ? Color.green : AmbientStyle.cyan).opacity(0.14))
                    .frame(width: 44, height: 44)
                Image(systemName: bluetooth.canWrite ? "checkmark" : "dot.radiowaves.left.and.right")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(bluetooth.canWrite ? Color.green : AmbientStyle.cyan)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(bluetooth.canWrite ? "Araç bağlantısı hazır" : "Araç bağlantısı")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(bluetooth.status)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AmbientStyle.muted)
                    .lineLimit(2)
            }

            Spacer(minLength: 4)

            Button {
                if bluetooth.isConnected {
                    bluetooth.disconnect()
                } else {
                    bluetooth.scanAndConnect()
                }
            } label: {
                Text(bluetooth.canWrite ? "Kes" : bluetooth.isConnected ? "Bağlanıyor" : "Bağlan")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(bluetooth.isConnected ? .white : AmbientStyle.background)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 10)
                    .background(bluetooth.isConnected ? Color.white.opacity(0.10) : AmbientStyle.cyan, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(bluetooth.isConnected && !bluetooth.canWrite)
            .accessibilityHint(bluetooth.canWrite ? "Kontrolcü bağlantısını keser" : "Yakındaki Peugeot ambiyans kontrolcüsüne bağlanır")
        }
        .padding(15)
        .background(AmbientStyle.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(.white.opacity(0.07), lineWidth: 1)
        }
    }

    private var lightingCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("AYDINLATMA")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(AmbientStyle.muted)
                    Text("Kabin ışıkları")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AmbientStyle.cyan)
                    .padding(10)
                    .background(AmbientStyle.cyan.opacity(0.12), in: Circle())
            }

            HStack(spacing: 12) {
                powerButton("Aç", symbol: "lightbulb.fill", command: .powerOn, isPrimary: true)
                powerButton("Kapat", symbol: "lightbulb", command: .powerOff, isPrimary: false)
            }
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [AmbientStyle.panelHighlight, AmbientStyle.panel],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(.white.opacity(0.08), lineWidth: 1)
        }
    }

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            sectionHeading("Renk", caption: "Bir tonu seç")
            HStack(spacing: 12) {
                colorButton("Kırmızı", subtitle: "Sportif", color: .red, command: .red)
                colorButton("Mavi", subtitle: "Sakin", color: Color(red: 0.20, green: 0.52, blue: 1.0), command: .blue)
            }
        }
    }

    private var brightnessSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            sectionHeading("Parlaklık", caption: "Kabin ışık seviyesini ayarla")
            HStack(spacing: 9) {
                brightnessButton("Kapalı", symbol: "sun.min", command: .brightnessOff)
                brightnessButton("Orta", symbol: "sun.max", command: .brightnessMedium)
                brightnessButton("Maksimum", symbol: "sun.max.fill", command: .brightnessMaximum)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(AmbientStyle.cyan.opacity(0.85))
            Text("Komut gönderimi gösterilir; kontrolcüden yanıt alınmaz.")
                .foregroundStyle(AmbientStyle.muted)
        }
        .font(.system(size: 11, weight: .medium))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 1)
    }

    private func sectionHeading(_ title: String, caption: String) -> some View {
        HStack(alignment: .lastTextBaseline) {
            Text(title)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            Text(caption)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AmbientStyle.muted)
        }
    }

    private func powerButton(
        _ title: String,
        symbol: String,
        command: BluetoothController.Command,
        isPrimary: Bool
    ) -> some View {
        Button {
            bluetooth.send(command)
        } label: {
            HStack(spacing: 9) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                Text("Işığı \(title)")
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundStyle(isPrimary ? AmbientStyle.background : .white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                isPrimary ? AmbientStyle.cyan : Color.white.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                if !isPrimary {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(.white.opacity(0.10), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!bluetooth.canWrite)
        .opacity(bluetooth.canWrite ? 1 : 0.48)
    }

    private func colorButton(
        _ title: String,
        subtitle: String,
        color: Color,
        command: BluetoothController.Command
    ) -> some View {
        Button {
            bluetooth.send(command)
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(color.gradient)
                    .frame(width: 28, height: 28)
                    .overlay {
                        Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1)
                    }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AmbientStyle.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AmbientStyle.muted)
            }
            .padding(.horizontal, 13)
            .frame(maxWidth: .infinity, minHeight: 67)
            .background(AmbientStyle.panel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(.white.opacity(0.07), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .disabled(!bluetooth.canWrite)
        .opacity(bluetooth.canWrite ? 1 : 0.48)
    }

    private func brightnessButton(
        _ title: String,
        symbol: String,
        command: BluetoothController.Command
    ) -> some View {
        Button {
            bluetooth.send(command)
        } label: {
            VStack(spacing: 9) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AmbientStyle.cyan)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 67)
            .background(AmbientStyle.panel, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .strokeBorder(.white.opacity(0.07), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .disabled(!bluetooth.canWrite)
        .opacity(bluetooth.canWrite ? 1 : 0.48)
    }
}
