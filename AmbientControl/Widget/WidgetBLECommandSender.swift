import CoreBluetooth
import Foundation

enum WidgetBLECommandSender {
    static func send(_ command: String) async throws {
        let session = BLEWriteSession(command: command)
        try await session.run()
    }
}

private final class BLEWriteSession: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    private let peripheralName = "ATW-FWD-89E1"
    private let serviceID = CBUUID(string: "FFE0")
    private let characteristicID = CBUUID(string: "FFE1")
    private let command: String
    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var continuation: CheckedContinuation<Void, Error>?
    private var timeout: DispatchWorkItem?

    init(command: String) {
        self.command = command
    }

    func run() async throws {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            timeout = DispatchWorkItem { [weak self] in
                self?.finish(throwing: BLEWriteError.timedOut)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 15, execute: timeout!)
            central = CBCentralManager(delegate: self, queue: .main)
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central.state == .poweredOn else {
            finish(throwing: BLEWriteError.bluetoothUnavailable)
            return
        }
        central.scanForPeripherals(withServices: nil)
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
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([serviceID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        finish(throwing: error ?? BLEWriteError.connectionFailed)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil,
              let service = peripheral.services?.first(where: { $0.uuid == serviceID }) else {
            finish(throwing: error ?? BLEWriteError.serviceMissing)
            return
        }
        peripheral.discoverCharacteristics([characteristicID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil,
              let characteristic = service.characteristics?.first(where: { $0.uuid == characteristicID }) else {
            finish(throwing: error ?? BLEWriteError.characteristicMissing)
            return
        }
        guard characteristic.properties.contains(.writeWithoutResponse),
              let data = command.data(using: .ascii),
              data.count <= peripheral.maximumWriteValueLength(for: .withoutResponse) else {
            finish(throwing: BLEWriteError.writeUnavailable)
            return
        }

        peripheral.writeValue(data, for: characteristic, type: .withoutResponse)
        // A write without response has no delegate callback. Keep the BLE
        // connection alive briefly so CoreBluetooth can transmit the queued
        // packet before finish() cancels the connection.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.finish()
        }
    }

    private func finish(throwing error: Error? = nil) {
        guard let continuation else { return }
        self.continuation = nil
        timeout?.cancel()
        timeout = nil
        central?.stopScan()
        if let peripheral {
            central?.cancelPeripheralConnection(peripheral)
        }
        if let error {
            continuation.resume(throwing: error)
        } else {
            continuation.resume()
        }
    }
}

private enum BLEWriteError: LocalizedError {
    case bluetoothUnavailable
    case timedOut
    case connectionFailed
    case serviceMissing
    case characteristicMissing
    case writeUnavailable

    var errorDescription: String? {
        switch self {
        case .bluetoothUnavailable: "Bluetooth kullanılamıyor veya kapalı."
        case .timedOut: "Kontrolcüye 15 saniye içinde bağlanılamadı."
        case .connectionFailed: "Kontrolcüye bağlanılamadı."
        case .serviceMissing: "FFE0 servisi bulunamadı."
        case .characteristicMissing: "FFE1 karakteristiği bulunamadı."
        case .writeUnavailable: "FFE1 yanıtsız yazmayı desteklemiyor."
        }
    }
}
