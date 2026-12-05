import AppIntents
import Foundation
import WidgetKit

enum AmbientAction: String, AppEnum {
    case powerOn
    case powerOff
    case red
    case blue
    case green
    case purple
    case pink
    case white

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Ambiyans komutu")
    static var caseDisplayRepresentations: [AmbientAction: DisplayRepresentation] = [
        .powerOn: "Işığı aç",
        .powerOff: "Işığı kapat",
        .red: "Kırmızı",
        .blue: "Mavi",
        .green: "Yeşil",
        .purple: "Mor",
        .pink: "Pembe",
        .white: "Beyaz"
    ]

    var payload: String {
        switch self {
        case .powerOn: "<0701>"
        case .powerOff: "<0700>"
        case .red: "<06ff0000>"
        case .blue: "<060000ff>"
        case .green: "<0600ff00>"
        case .purple: "<06800080>"
        case .pink: "<06ff69b4>"
        case .white: "<06ffffff>"
        }
    }
}

enum AmbientSharedPreferences {
    static let suiteName = "group.com.hazarikizler.AmbientControl"
    private static let powerKey = "widgetLastRequestedPower"
    private static let brightnessKey = "widgetLastRequestedBrightness"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    static var requestedPower: Bool {
        defaults.object(forKey: powerKey) as? Bool ?? false
    }

    static var requestedBrightness: Int {
        min(9, max(0, defaults.object(forKey: brightnessKey) as? Int ?? 5))
    }

    static func setRequestedPower(_ isOn: Bool) {
        defaults.set(isOn, forKey: powerKey)
    }

    static func setRequestedBrightness(_ brightness: Int) {
        defaults.set(min(9, max(0, brightness)), forKey: brightnessKey)
    }

    static func brightnessPayload(_ brightness: Int) -> String {
        String(format: "<0200%02X>", min(9, max(0, brightness)))
    }
}

struct SendAmbientCommandIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans rengini değiştir"
    static var description = IntentDescription("Peugeot 308 ambiyans komutunu gönderir.")
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Komut") var action: AmbientAction

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { .background }

    init() { action = .red }
    init(action: AmbientAction) { self.action = action }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await BluetoothController.shared.sendFromWidget(action.payload)
        WidgetCenter.shared.reloadTimelines(ofKind: "AmbientControlWidget")
        return .result(dialog: "Komut gönderildi. Kontrolcü yanıtı alınmıyor.")
    }
}

struct SetAmbientPowerIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans ışığını aç veya kapat"
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Açık") var isOn: Bool

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { .background }

    init() { isOn = false }
    init(isOn: Bool) { self.isOn = isOn }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            try await BluetoothController.shared.sendFromWidget(isOn ? AmbientAction.powerOn.payload : AmbientAction.powerOff.payload)
            AmbientSharedPreferences.setRequestedPower(isOn)
            WidgetCenter.shared.reloadTimelines(ofKind: "AmbientControlWidget")
            return .result(dialog: "Açma veya kapatma komutu gönderildi.")
        } catch {
            return .result(dialog: "Komut gönderilemedi: \(error.localizedDescription)")
        }
    }
}

struct AdjustAmbientBrightnessIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans parlaklığını ayarla"
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Yön") var direction: Int

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { .background }

    init() { direction = 1 }
    init(direction: Int) { self.direction = direction }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let current = AmbientSharedPreferences.requestedBrightness
        let next = min(9, max(0, current + direction.signum()))
        let command = AmbientSharedPreferences.brightnessPayload(next)

        do {
            try await BluetoothController.shared.sendFromWidget(command)
            AmbientSharedPreferences.setRequestedBrightness(next)
            WidgetCenter.shared.reloadTimelines(ofKind: "AmbientControlWidget")
            return .result(dialog: "Parlaklık komutu gönderildi.")
        } catch {
            return .result(dialog: "Parlaklık değiştirilemedi: \(error.localizedDescription)")
        }
    }
}

