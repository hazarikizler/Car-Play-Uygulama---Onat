import AppIntents
import SwiftUI
import WidgetKit

enum AmbientAction: String, AppEnum {
    case powerOn
    case powerOff
    case red
    case blue

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Ambiyans komutu")
    static var caseDisplayRepresentations: [AmbientAction: DisplayRepresentation] = [
        .powerOn: "Işığı aç",
        .powerOff: "Işığı kapat",
        .red: "Kırmızı",
        .blue: "Mavi"
    ]

    var payload: String {
        switch self {
        case .powerOn: "<0701>"
        case .powerOff: "<0700>"
        case .red: "<06ff0000>"
        case .blue: "<060000ff>"
        }
    }
}

private enum WidgetPreferences {
    static let powerKey = "widgetLastRequestedPower"
    static let brightnessKey = "widgetLastRequestedBrightness"

    static var requestedPower: Bool {
        UserDefaults.standard.object(forKey: powerKey) as? Bool ?? false
    }

    static var requestedBrightness: Int {
        UserDefaults.standard.object(forKey: brightnessKey) as? Int ?? 5
    }
}

struct SendAmbientCommandIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans rengini değiştir"
    static var description = IntentDescription("Doğrulanmış Peugeot 308 ambiyans komutunu gönderir.")
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Komut") var action: AmbientAction

    init() {
        action = .red
    }

    init(action: AmbientAction) {
        self.action = action
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await WidgetBLECommandSender.send(action.payload)
        return .result(dialog: "Komut gönderildi. Kontrolcü yanıtı alınmıyor.")
    }
}

struct SetAmbientPowerIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans ışığını aç veya kapat"
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Açık") var isOn: Bool

    init() {
        isOn = false
    }

    init(isOn: Bool) {
        self.isOn = isOn
    }

    func perform() async throws -> some IntentResult {
        let command = isOn ? AmbientAction.powerOn.payload : AmbientAction.powerOff.payload
        try await WidgetBLECommandSender.send(command)
        UserDefaults.standard.set(isOn, forKey: WidgetPreferences.powerKey)
        return .result()
    }
}

struct AdjustAmbientBrightnessIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans parlaklığını ayarla"
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Yön") var direction: Int

    init() {
        direction = 1
    }

    init(direction: Int) {
        self.direction = direction
    }

    func perform() async throws -> some IntentResult {
        let current = WidgetPreferences.requestedBrightness
        let next: Int
        if direction < 0 {
            next = current > 5 ? 5 : 0
        } else {
            next = current < 5 ? 5 : 9
        }

        let command: String
        switch next {
        case 0: command = "<020000>"
        case 5: command = "<020005>"
        default: command = "<020009>"
        }

        try await WidgetBLECommandSender.send(command)
        UserDefaults.standard.set(next, forKey: WidgetPreferences.brightnessKey)
        return .result()
    }
}

struct AmbientWidgetEntry: TimelineEntry {
    let date: Date
    let requestedPower: Bool
    let requestedBrightness: Int
}

struct AmbientWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> AmbientWidgetEntry {
        AmbientWidgetEntry(date: .now, requestedPower: false, requestedBrightness: 5)
    }

    func getSnapshot(in context: Context, completion: @escaping (AmbientWidgetEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AmbientWidgetEntry>) -> Void) {
        completion(Timeline(entries: [currentEntry()], policy: .never))
    }

    private func currentEntry() -> AmbientWidgetEntry {
        AmbientWidgetEntry(
            date: .now,
            requestedPower: WidgetPreferences.requestedPower,
            requestedBrightness: WidgetPreferences.requestedBrightness
        )
    }
}

struct AmbientWidgetView: View {
    let entry: AmbientWidgetEntry

    private var brightnessProgress: CGFloat {
        CGFloat(entry.requestedBrightness) / 9
    }

    var body: some View {
        VStack(spacing: 15) {
            powerControl

            HStack(spacing: 8) {
                colorDot(.red, action: .red, label: "Kırmızı")
                colorDot(Color(red: 0.18, green: 0.48, blue: 1.0), action: .blue, label: "Mavi")
                colorDot(.green, action: nil, label: "Yeşil; komutu henüz doğrulanmadı")
                colorDot(.purple, action: nil, label: "Mor; komutu henüz doğrulanmadı")
                colorDot(.pink, action: nil, label: "Pembe; komutu henüz doğrulanmadı")
                colorDot(.white, action: nil, label: "Beyaz; komutu henüz doğrulanmadı")
            }

            brightnessControl
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 15)
        .containerBackground(for: .widget) {
            CarbonWidgetBackground()
        }
    }

    private var powerControl: some View {
        Toggle(
            isOn: entry.requestedPower,
            intent: SetAmbientPowerIntent(isOn: !entry.requestedPower)
        ) {
            Image(systemName: "power")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color(red: 0.79, green: 0.88, blue: 0.96))
        }
        .labelsHidden()
        .toggleStyle(CarbonPowerToggleStyle())
        .accessibilityLabel("Işık aç/kapat")
        .accessibilityValue(entry.requestedPower ? "Son istek açık" : "Son istek kapalı")
    }

    private var brightnessControl: some View {
        HStack(spacing: 10) {
            Button(intent: AdjustAmbientBrightnessIntent(direction: -1)) {
                Image(systemName: "minus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color(red: 0.74, green: 0.84, blue: 0.93))
                    .frame(width: 22, height: 22)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Parlaklığı azalt")

            BrightnessTrack(progress: brightnessProgress)
                .frame(maxWidth: .infinity)

            Button(intent: AdjustAmbientBrightnessIntent(direction: 1)) {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color(red: 0.74, green: 0.84, blue: 0.93))
                    .frame(width: 22, height: 22)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Parlaklığı artır")
        }
    }

    @ViewBuilder
    private func colorDot(_ color: Color, action: AmbientAction?, label: String) -> some View {
        let dot = Circle()
            .fill(color)
            .frame(width: 17, height: 17)
            .overlay {
                Circle().strokeBorder(.white.opacity(0.5), lineWidth: 0.75)
            }

        if let action {
            Button(intent: SendAmbientCommandIntent(action: action)) {
                dot
                    .padding(3)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        } else {
            dot
                .opacity(0.42)
                .accessibilityLabel(label)
        }
    }
}

private struct CarbonPowerToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label

            Capsule()
                .fill(configuration.isOn ? Color(red: 0.55, green: 0.72, blue: 0.87).opacity(0.45) : .white.opacity(0.14))
                .frame(width: 55, height: 28)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle()
                        .fill(LinearGradient(
                            colors: [.white, Color(red: 0.79, green: 0.86, blue: 0.92)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 22, height: 22)
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .padding(3)
                }
                .contentShape(Capsule())
                .onTapGesture {
                    configuration.isOn.wrappedValue.toggle()
                }
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

private struct BrightnessTrack: View {
    let progress: CGFloat

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.13))

                Capsule()
                    .fill(LinearGradient(
                        colors: [Color(red: 0.50, green: 0.72, blue: 0.91), Color(red: 0.78, green: 0.88, blue: 0.96)],
                        startPoint: .leading,
                        endPoint: .trailing
                    ))
                    .frame(width: geometry.size.width * progress)

                Circle()
                    .fill(Color(red: 0.91, green: 0.95, blue: 0.98))
                    .frame(width: 12, height: 12)
                    .shadow(color: Color(red: 0.50, green: 0.72, blue: 0.91).opacity(0.6), radius: 5)
                    .offset(x: max(0, min(geometry.size.width - 12, geometry.size.width * progress - 6)))
            }
            .frame(height: 6)
            .frame(maxHeight: .infinity)
        }
        .frame(height: 22)
        .accessibilityHidden(true)
    }
}

private struct CarbonWidgetBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.045, green: 0.055, blue: 0.075), Color(red: 0.012, green: 0.018, blue: 0.027)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            LinearGradient(
                colors: [.white.opacity(0.045), .clear, .white.opacity(0.025)],
                startPoint: .top,
                endPoint: .bottom
            )

            Canvas { context, size in
                var weave = Path()
                for index in 0..<28 {
                    let offset = CGFloat(index) * 12 - size.height
                    weave.move(to: CGPoint(x: offset, y: 0))
                    weave.addLine(to: CGPoint(x: offset + size.height, y: size.height))
                }
                context.stroke(weave, with: .color(.white.opacity(0.018)), lineWidth: 0.7)
            }

            RadialGradient(
                colors: [Color(red: 0.47, green: 0.67, blue: 0.83).opacity(0.17), .clear],
                center: .topTrailing,
                startRadius: 2,
                endRadius: 180
            )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color(red: 0.63, green: 0.76, blue: 0.88).opacity(0.20), lineWidth: 1)
        }
    }
}

@main
struct AmbientControlWidget: Widget {
    let kind = "AmbientControlWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AmbientWidgetProvider()) { entry in
            AmbientWidgetView(entry: entry)
        }
        .configurationDisplayName("Peugeot ambiyans")
        .description("Ambiyans ışığı, renk ve parlaklık kontrolleri.")
        .supportedFamilies([.systemSmall])
    }
}
