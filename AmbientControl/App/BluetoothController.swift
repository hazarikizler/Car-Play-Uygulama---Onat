import CoreBluetooth
import Combine
import Foundation
import WidgetKit

final class BluetoothController: NSObject, ObservableObject {
    static let shared = BluetoothController()

    enum Command: String, CaseIterable, Identifiable {
        case powerOn = "<0701>"
        case powerOff = "<0700>"
        case red = "<06ff0000>"
        case blue = "<060000ff>"
        case green = "<0600ff00>"
        case purple = "<06800080>"
        case pink = "<06ff69b4>"
        case white = "<06ffffff>"
        case brightnessOff = "<020000>"
        case brightnessMedium = "<020005>"
        case brightnessMaximum = "<020009>"

        var id: String { rawValue }
    }

    @Published private(set) var status = "Bluetooth hazırlanıyor"
    @Published private(set) var isConnected = false
    @Published private(set) var canWrite = false
    @Published private(set) var lastCommand = ""
    @Published private(set) var brightnessLevel = 5

    private let peripheralName = "ATW-FWD-89E1"
    private let serviceID = CBUUID(string: "FFE0")
    private let characteristicID = CBUUID(string: "FFE1")
    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?
    private var pendingIntentCommand: String?
    private var pendingIntentContinuation: CheckedContinuation<Void, Error>?
    private var pendingIntentTimeout: DispatchWorkItem?

    override init() {
        super.init()
        brightnessLevel = AmbientSharedPreferences.requestedBrightness
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func scanAndConnect() {
        guard central.state == .poweredOn else {
            status = "iPhone Bluetooth açık olmalı"
            return
        }
        status = "ATW-FWD-89E1 aranıyor"
        central.scanForPeripherals(withServices: nil)
    }

    func disconnect() {
        guard let peripheral else { return }
        central.cancelPeripheralConnection(peripheral)
        status = "Bağlantı kesiliyor"
    }

    func send(_ command: Command) {
        let brightness: Int? = switch command {
        case .brightnessOff: 0
        case .brightnessMedium: 5
        case .brightnessMaximum: 9
        default: nil
        }
        sendPayload(command.rawValue, brightness: brightness)
    }

    func sendBrightness(_ level: Int) {
        guard (0...9).contains(level) else { return }
        sendPayload(AmbientSharedPreferences.brightnessPayload(level), brightness: level)
    }

    private func sendPayload(_ payload: String, brightness: Int? = nil) {
        guard isConnected, canWrite,
              let peripheral,
              let writeCharacteristic,
              let data = payload.data(using: .ascii) else {
            status = "FFE1 yazmaya hazır değil"
            return
        }

        guard data.count <= peripheral.maximumWriteValueLength(for: .withoutResponse) else {
            status = "Komut BLE paket sınırını aşıyor"
            return
        }

        peripheral.writeValue(data, for: writeCharacteristic, type: .withoutResponse)
        if payload == Command.powerOn.rawValue { AmbientSharedPreferences.setRequestedPower(true) }
        if payload == Command.powerOff.rawValue { AmbientSharedPreferences.setRequestedPower(false) }
        if let brightness {
            brightnessLevel = brightness
            AmbientSharedPreferences.setRequestedBrightness(brightness)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "AmbientControlWidget")
        lastCommand = payload
        status = "Komut gönderildi. Kontrolcü yanıtı alınmıyor."
    }

    func sendFromWidget(_ payload: String) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            guard pendingIntentContinuation == nil else {
                continuation.resume(throwing: WidgetCommandError.busy)
                return
            }

            pendingIntentCommand = payload
            pendingIntentContinuation = continuation
            let timeout = DispatchWorkItem { [weak self] in
                self?.finishWidgetCommand(throwing: WidgetCommandError.timedOut)
            }
            pendingIntentTimeout = timeout
            DispatchQueue.main.asyncAfter(deadline: .now() + 15, execute: timeout)

            if canWrite, let peripheral, let writeCharacteristic {
                writeWidgetPayload(payload, to: peripheral, characteristic: writeCharacteristic)
            } else if central.state == .poweredOn {
                status = "Widget komutu için kontrolcü aranıyor"
                // The foreground app scans without a UUID filter because this controller
                // may not advertise FFE0. Keep the widget path identical so it can find it.
                central.scanForPeripherals(withServices: nil)
            } else if central.state == .poweredOff || central.state == .unauthorized || central.state == .unsupported {
                finishWidgetCommand(throwing: WidgetCommandError.bluetoothUnavailable)
            }
        }
    }

    private func writeWidgetPayload(_ payload: String, to peripheral: CBPeripheral, characteristic: CBCharacteristic) {
        guard let data = payload.data(using: .ascii),
              characteristic.properties.contains(.writeWithoutResponse),
              data.count <= peripheral.maximumWriteValueLength(for: .withoutResponse) else {
            finishWidgetCommand(throwing: WidgetCommandError.writeUnavailable)
            return
        }

        peripheral.writeValue(data, for: characteristic, type: .withoutResponse)
        if payload == Command.powerOn.rawValue { AmbientSharedPreferences.setRequestedPower(true) }
        if payload == Command.powerOff.rawValue { AmbientSharedPreferences.setRequestedPower(false) }
        if payload.hasPrefix("<0200"), payload.hasSuffix(">"),
           let level = Int(payload.dropFirst(5).dropLast(), radix: 16), (0...9).contains(level) {
            brightnessLevel = level
            AmbientSharedPreferences.setRequestedBrightness(level)
        }
        lastCommand = payload
        status = "Widget komutu gönderildi. Kontrolcü yanıtı alınmıyor."
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.finishWidgetCommand()
        }
    }

    private func finishWidgetCommand(throwing error: Error? = nil) {
        guard let continuation = pendingIntentContinuation else { return }
        pendingIntentContinuation = nil
        pendingIntentCommand = nil
        pendingIntentTimeout?.cancel()
        pendingIntentTimeout = nil
        central.stopScan()
        if let error {
            continuation.resume(throwing: error)
        } else {
            continuation.resume()
        }
    }

    private func resetConnection() {
        isConnected = false
        canWrite = false
        writeCharacteristic = nil
        peripheral = nil
    }
}

extension BluetoothController: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            status = "Bağlanmaya hazır"
            if pendingIntentCommand != nil {
                central.scanForPeripherals(withServices: nil)
            }
        case .poweredOff:
            status = "iPhone Bluetooth kapalı"
            finishWidgetCommand(throwing: WidgetCommandError.bluetoothUnavailable)
        case .unauthorized:
            status = "Bluetooth izni gerekli"
            finishWidgetCommand(throwing: WidgetCommandError.bluetoothUnavailable)
        case .unsupported:
            status = "Bu iPhone BLE desteklemiyor"
            finishWidgetCommand(throwing: WidgetCommandError.bluetoothUnavailable)
        case .resetting, .unknown:
            status = "Bluetooth hazırlanıyor"
        @unknown default:
            status = "Bluetooth durumu bilinmiyor"
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let advertisedName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        guard peripheral.name == peripheralName || advertisedName == peripheralName else { return }

        central.stopScan()
        self.peripheral = peripheral
        peripheral.delegate = self
        status = "Kontrolcüye bağlanıyor"
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        isConnected = true
        status = "FFE0 servisi aranıyor"
        peripheral.discoverServices([serviceID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        resetConnection()
        status = error.map { "Bağlantı kurulamadı: \($0.localizedDescription)" } ?? "Bağlantı kurulamadı"
        finishWidgetCommand(throwing: error ?? WidgetCommandError.connectionFailed)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        resetConnection()
        status = error.map { "Bağlantı kesildi: \($0.localizedDescription)" } ?? "Bağlantı kesildi"
        finishWidgetCommand(throwing: error ?? WidgetCommandError.connectionFailed)
    }
}

extension BluetoothController: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil,
              let service = peripheral.services?.first(where: { $0.uuid == serviceID }) else {
            status = "FFE0 servisi bulunamadı"
            finishWidgetCommand(throwing: error ?? WidgetCommandError.serviceMissing)
            return
        }
        status = "FFE1 karakteristiği aranıyor"
        peripheral.discoverCharacteristics([characteristicID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil,
              let characteristic = service.characteristics?.first(where: { $0.uuid == characteristicID }) else {
            status = "FFE1 karakteristiği bulunamadı"
            finishWidgetCommand(throwing: error ?? WidgetCommandError.characteristicMissing)
            return
        }

        guard characteristic.properties.contains(.writeWithoutResponse) else {
            status = "FFE1 yanıtsız yazmayı desteklemiyor"
            finishWidgetCommand(throwing: WidgetCommandError.writeUnavailable)
            return
        }

        writeCharacteristic = characteristic
        canWrite = true
        status = "Bağlı ve komut göndermeye hazır"
        if let pendingIntentCommand {
            writeWidgetPayload(pendingIntentCommand, to: peripheral, characteristic: characteristic)
        }
    }
}

private enum WidgetCommandError: LocalizedError {
    case busy
    case timedOut
    case writeUnavailable
    case bluetoothUnavailable
    case connectionFailed
    case serviceMissing
    case characteristicMissing

    var errorDescription: String? {
        switch self {
        case .busy: "Başka bir widget komutu sürüyor."
        case .timedOut: "Kontrolcüye 15 saniye içinde bağlanılamadı."
        case .writeUnavailable: "FFE1 karakteristiğine yazılamadı."
        case .bluetoothUnavailable: "Bluetooth açık olmalı ve izni bulunmalı."
        case .connectionFailed: "Kontrolcü bağlantısı kurulamadı."
        case .serviceMissing: "FFE0 servisi bulunamadı."
        case .characteristicMissing: "FFE1 karakteristiği bulunamadı."
        }
    }
}

