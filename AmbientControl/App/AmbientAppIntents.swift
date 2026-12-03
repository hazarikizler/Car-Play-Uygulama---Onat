import AppIntents
import Foundation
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
        defaults.object(forKey: brightnessKey) as? Int ?? 5
    }

    static func setRequestedPower(_ isOn: Bool) {
        defaults.set(isOn, forKey: powerKey)
    }

    static func setRequestedBrightness(_ brightness: Int) {
        defaults.set(brightness, forKey: brightnessKey)
    }
}

private enum AmbientIntentExecution {
    @available(iOS 26.0, *)
    static var allowedTargets: IntentExecutionTargets { .main }

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { .background }
}

struct SendAmbientCommandIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans rengini değiştir"
    static var description = IntentDescription("Doğrulanmış Peugeot 308 ambiyans komutunu gönderir.")
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Komut") var action: AmbientAction

    @available(iOS 26.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { AmbientIntentExecution.allowedTargets }

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { AmbientIntentExecution.supportedModes }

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
    static var allowedExecutionTargets: IntentExecutionTargets { AmbientIntentExecution.allowedTargets }

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { AmbientIntentExecution.supportedModes }

    init() { isOn = false }
    init(isOn: Bool) { self.isOn = isOn }

    func perform() async throws -> some IntentResult {
        try await BluetoothController.shared.sendFromWidget(isOn ? AmbientAction.powerOn.payload : AmbientAction.powerOff.payload)
        AmbientSharedPreferences.setRequestedPower(isOn)
        WidgetCenter.shared.reloadTimelines(ofKind: "AmbientControlWidget")
        return .result()
    }
}

struct AdjustAmbientBrightnessIntent: AppIntent {
    static var title: LocalizedStringResource = "Ambiyans parlaklığını ayarla"
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Yön") var direction: Int

    @available(iOS 26.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { AmbientIntentExecution.allowedTargets }

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { AmbientIntentExecution.supportedModes }

    init() { direction = 1 }
    init(direction: Int) { self.direction = direction }

    func perform() async throws -> some IntentResult {
        let current = AmbientSharedPreferences.requestedBrightness
        let next = direction < 0 ? (current > 5 ? 5 : 0) : (current < 5 ? 5 : 9)
        let command = switch next {
        case 0: "<020000>"
        case 5: "<020005>"
        default: "<020009>"
        }

        try await BluetoothController.shared.sendFromWidget(command)
        AmbientSharedPreferences.setRequestedBrightness(next)
        WidgetCenter.shared.reloadTimelines(ofKind: "AmbientControlWidget")
        return .result()
    }
}
