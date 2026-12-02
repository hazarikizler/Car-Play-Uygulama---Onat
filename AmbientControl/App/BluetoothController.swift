import CoreBluetooth
import Combine
import Foundation

final class BluetoothController: NSObject, ObservableObject {
    enum Command: String, CaseIterable, Identifiable {
        case powerOn = "<0701>"
        case powerOff = "<0700>"
        case red = "<06ff0000>"
        case blue = "<060000ff>"
        case brightnessOff = "<020000>"
        case brightnessMedium = "<020005>"
        case brightnessMaximum = "<020009>"

        var id: String { rawValue }
    }

    @Published private(set) var status = "Bluetooth hazırlanıyor"
    @Published private(set) var isConnected = false
    @Published private(set) var canWrite = false
    @Published private(set) var lastCommand = ""

    private let peripheralName = "ATW-FWD-89E1"
    private let serviceID = CBUUID(string: "FFE0")
    private let characteristicID = CBUUID(string: "FFE1")
    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?

    override init() {
        super.init()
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
        guard isConnected, canWrite,
              let peripheral,
              let writeCharacteristic,
              let data = command.rawValue.data(using: .ascii) else {
            status = "FFE1 yazmaya hazır değil"
            return
        }

        guard data.count <= peripheral.maximumWriteValueLength(for: .withoutResponse) else {
            status = "Komut BLE paket sınırını aşıyor"
            return
        }

        peripheral.writeValue(data, for: writeCharacteristic, type: .withoutResponse)
        lastCommand = command.rawValue
        status = "Komut gönderildi. Kontrolcü yanıtı alınmıyor."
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
        case .poweredOff:
            status = "iPhone Bluetooth kapalı"
        case .unauthorized:
            status = "Bluetooth izni gerekli"
        case .unsupported:
            status = "Bu iPhone BLE desteklemiyor"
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
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        resetConnection()
        status = error.map { "Bağlantı kesildi: \($0.localizedDescription)" } ?? "Bağlantı kesildi"
    }
}

extension BluetoothController: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil,
              let service = peripheral.services?.first(where: { $0.uuid == serviceID }) else {
            status = "FFE0 servisi bulunamadı"
            return
        }
        status = "FFE1 karakteristiği aranıyor"
        peripheral.discoverCharacteristics([characteristicID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil,
              let characteristic = service.characteristics?.first(where: { $0.uuid == characteristicID }) else {
            status = "FFE1 karakteristiği bulunamadı"
            return
        }

        guard characteristic.properties.contains(.writeWithoutResponse) else {
            status = "FFE1 yanıtsız yazmayı desteklemiyor"
            return
        }

        writeCharacteristic = characteristic
        canWrite = true
        status = "Bağlı ve komut göndermeye hazır"
    }
}
