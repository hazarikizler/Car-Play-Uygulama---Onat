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

struct SendAmbientCommandIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans ışığını kontrol et"
    static var description = IntentDescription("Peugeot 308 ambiyans ışığına bir doğrulanmış komut gönderir.")
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    static var supportedModes: IntentModes = [.background]

    @Parameter(title: "Komut") var action: AmbientAction

    init() {
        action = .powerOn
    }

    init(action: AmbientAction) {
        self.action = action
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await WidgetBLECommandSender.send(action.payload)
        return .result(dialog: "Komut gönderildi. Kontrolcü yanıtı alınmıyor.")
    }
}

struct AmbientWidgetEntry: TimelineEntry {
    let date: Date
}

struct AmbientWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> AmbientWidgetEntry {
        AmbientWidgetEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (AmbientWidgetEntry) -> Void) {
        completion(AmbientWidgetEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AmbientWidgetEntry>) -> Void) {
        completion(Timeline(entries: [AmbientWidgetEntry(date: .now)], policy: .never))
    }
}

struct AmbientWidgetView: View {
    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                actionButton("Aç", symbol: "lightbulb.fill", action: .powerOn)
                actionButton("Kapat", symbol: "lightbulb", action: .powerOff)
            }
            HStack(spacing: 10) {
                actionButton("Kırmızı", symbol: "circle.fill", action: .red, tint: .red)
                actionButton("Mavi", symbol: "circle.fill", action: .blue, tint: .blue)
            }
        }
        .padding(12)
        .containerBackground(.black, for: .widget)
    }

    private func actionButton(
        _ title: String,
        symbol: String,
        action: AmbientAction,
        tint: Color = .white
    ) -> some View {
        Button(intent: SendAmbientCommandIntent(action: action)) {
            Label(title, systemImage: symbol)
                .font(.caption2.weight(.semibold))
                .labelStyle(.titleAndIcon)
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}

@main
struct AmbientControlWidget: Widget {
    let kind = "AmbientControlWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AmbientWidgetProvider()) { _ in
            AmbientWidgetView()
        }
        .configurationDisplayName("Peugeot ambiyans")
        .description("Ambiyans ışığını aç, kapat veya rengi değiştir.")
        .supportedFamilies([.systemSmall])
    }
}
