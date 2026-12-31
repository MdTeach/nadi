import Combine
import CoreBluetooth
import Foundation
import NadiSDK
import UIKit

struct DiscoveredStrap: Identifiable {
    let peripheral: CBPeripheral
    let name: String
    var rssi: Int

    var id: UUID { peripheral.identifier }
}

/// The newest reading Nadi has from the strap, kept across drops and launches.
struct LastReading: Codable, Equatable {
    var strapName: String
    var bpm: Int?
    var battery: Int?
    var at: Date
    /// When the strap last reported `battery`. It reports far less often than heart rate.
    var batteryAt: Date?
}

struct HRPoint: Identifiable {
    let at: Date
    let bpm: Int

    var id: Date { at }
}

final class BLEManager: NSObject, ObservableObject {
    enum Phase: Equatable {
        case unavailable(String)
        case idle
        case scanning
        case connecting(String)
        case connected(String)
    }

    static let heartRateService = CBUUID(string: "180D")
    static let heartRateMeasurement = CBUUID(string: "2A37")
    static let batteryService = CBUUID(string: "180F")
    static let batteryLevel = CBUUID(string: "2A19")
    static let whoop4Service = CBUUID(string: "61080001-8D6D-82B8-614A-1C8CB0F8DCC6")
    static let whoop4Events = CBUUID(string: "61080004-8D6D-82B8-614A-1C8CB0F8DCC6")

    private static let chartWindow: TimeInterval = 300
    private static let rememberedStrapKey = "rememberedStrap"
    private static let lastReadingKey = "lastReading"
    private static let lastReadingSaveInterval: TimeInterval = 15
    private static let rssiInterval: TimeInterval = 5
    /// The strap rarely announces a new battery level by itself, so Nadi asks.
    private static let batteryReadInterval: TimeInterval = 60

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var straps: [DiscoveredStrap] = []
    @Published private(set) var bpm: Int?
    @Published private(set) var hrv: HrvResult?
    @Published private(set) var battery: Int?
    /// When the latest heart-rate packet and the latest battery level arrived.
    @Published private(set) var heartRateAt: Date?
    @Published private(set) var batteryAt: Date?
    /// Nil until the strap says, which it does on its own every few minutes.
    @Published private(set) var charging: Bool?
    @Published private(set) var history: [HRPoint] = []
    @Published private(set) var lastPacket: HeartRateMeasurement?
    @Published private(set) var lastPacketHex: String?
    @Published private(set) var capturedPackets = 0
    @Published private(set) var captureURL: URL?
    /// Survives a dropped connection and a relaunch, so the app has something to show while it reconnects.
    @Published private(set) var lastReading: LastReading?
    /// Why the strap last dropped, and how many times it has since launch.
    @Published private(set) var lastDrop: String?
    @Published private(set) var dropCount = 0
    /// Bluetooth signal strength of the live connection, in dBm.
    @Published private(set) var rssi: Int?

    private var central: CBCentralManager!
    private var mock: MockFeed?
    private var peripheral: CBPeripheral?
    private var session = LiveSession()
    private let capture = CaptureStore()
    private var lastReadingSavedAt = Date.distantPast
    private var rssiReadAt = Date.distantPast
    private var batteryCharacteristic: CBCharacteristic?
    private var batteryReadAt = Date.distantPast

    var isMock: Bool { mock != nil }

    /// The identifier iOS gives the remembered strap. It is specific to this phone.
    var strapID: UUID? {
        peripheral?.identifier ?? UserDefaults.standard.string(forKey: Self.rememberedStrapKey).flatMap(UUID.init)
    }

    override init() {
        super.init()
        if let data = UserDefaults.standard.data(forKey: Self.lastReadingKey) {
            lastReading = try? JSONDecoder().decode(LastReading.self, from: data)
        }
        if let configuration = MockFeed.requestedConfiguration() {
            mock = MockFeed(configuration: configuration) { [weak self] characteristic, data, at in
                self?.receive(characteristic: CBUUID(string: characteristic), data: data, at: at)
            }
            startMock()
        } else {
            central = CBCentralManager(delegate: self, queue: .main)
        }
    }

    func scan() {
        if mock != nil { return startMock() }
        guard central.state == .poweredOn else { return }
        straps = []
        // A strap the system already holds a connection to does not advertise, so list those first.
        for held in central.retrieveConnectedPeripherals(withServices: [Self.heartRateService]) {
            upsert(held, name: held.name, rssi: 0)
        }
        central.scanForPeripherals(withServices: nil)
        phase = .scanning
    }

    func connect(_ strap: DiscoveredStrap) {
        connect(strap.peripheral, name: strap.name)
    }

    /// Disconnects and forgets the strap, so Nadi stops reconnecting to it.
    func disconnect() {
        if let mock {
            mock.stop()
            resetReadings()
            phase = .idle
            return
        }
        UserDefaults.standard.removeObject(forKey: Self.rememberedStrapKey)
        UserDefaults.standard.removeObject(forKey: Self.lastReadingKey)
        lastReading = nil
        if let peripheral { central.cancelPeripheralConnection(peripheral) }
        if case .connecting = phase {
            resetReadings()
            phase = .idle
        }
    }

    private func startMock() {
        guard let mock else { return }
        resetReadings()
        phase = .connected(mock.strapName)
        mock.start()
    }

    private func receive(characteristic: CBUUID, data: Data, at now: Date) {
        if mock == nil {
            capture.record(characteristic: characteristic.uuidString, data: data, at: now)
            capturedPackets = capture.packetCount
        } else {
            capturedPackets += 1
        }
        switch characteristic {
        case Self.heartRateMeasurement:
            heartRateAt = now
            ingest(data, at: now)
        case Self.batteryLevel:
            battery = data.first.map(Int.init)
            batteryAt = now
            batteryReadAt = now
        case Self.whoop4Events:
            apply(parseBatteryEvent(data: data), at: now)
        default:
            break
        }
        remember(at: now)
        guard let peripheral else { return }
        if now.timeIntervalSince(rssiReadAt) >= Self.rssiInterval {
            rssiReadAt = now
            peripheral.readRSSI()
        }
        if let batteryCharacteristic, now.timeIntervalSince(batteryReadAt) >= Self.batteryReadInterval {
            batteryReadAt = now
            peripheral.readValue(for: batteryCharacteristic)
        }
    }

    private func apply(_ event: BatteryEvent?, at now: Date) {
        switch event {
        case .level(let percent, _, let isCharging):
            // Rounded down, as the strap does for its standard battery level.
            battery = Int(percent)
            batteryAt = now
            charging = isCharging
        case .chargingStarted:
            charging = true
        case .chargingStopped:
            charging = false
        case nil:
            break
        }
    }

    private func remember(at now: Date) {
        guard case .connected(let name) = phase, mock == nil else { return }
        let reading = LastReading(strapName: name, bpm: bpm, battery: battery, at: now, batteryAt: batteryAt)
        lastReading = reading
        guard now.timeIntervalSince(lastReadingSavedAt) >= Self.lastReadingSaveInterval else { return }
        lastReadingSavedAt = now
        if let data = try? JSONEncoder().encode(reading) {
            UserDefaults.standard.set(data, forKey: Self.lastReadingKey)
        }
    }

    /// Ends a connection that dropped by itself, keeping the readings on screen for the reconnect.
    private func connectionLost(_ error: Error?) {
        dropCount += 1
        let time = Date().formatted(date: .omitted, time: .standard)
        lastDrop = "\(time): \(error?.localizedDescription ?? "the strap closed the connection")"
        peripheral = nil
        batteryCharacteristic = nil
        charging = nil
        hrv = nil
        rssi = nil
        session = LiveSession()
        capture.end()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func connect(_ peripheral: CBPeripheral, name: String) {
        central.stopScan()
        self.peripheral = peripheral
        peripheral.delegate = self
        phase = .connecting(name)
        // A connection request never times out, so this also waits for a strap that is out of range.
        central.connect(peripheral)
    }

    private func reconnectToRememberedStrap() -> Bool {
        guard
            let saved = UserDefaults.standard.string(forKey: Self.rememberedStrapKey),
            let id = UUID(uuidString: saved),
            let known = central.retrievePeripherals(withIdentifiers: [id]).first
        else { return false }
        connect(known, name: known.name ?? "your strap")
        return true
    }

    private func upsert(_ peripheral: CBPeripheral, name: String?, rssi: Int) {
        let name = name ?? "Unnamed strap"
        if let index = straps.firstIndex(where: { $0.id == peripheral.identifier }) {
            straps[index].rssi = rssi
        } else {
            straps.append(DiscoveredStrap(peripheral: peripheral, name: name, rssi: rssi))
        }
    }

    private func resetReadings() {
        peripheral = nil
        batteryCharacteristic = nil
        bpm = nil
        rssi = nil
        hrv = nil
        battery = nil
        heartRateAt = nil
        batteryAt = nil
        charging = nil
        history = []
        lastPacket = nil
        lastPacketHex = nil
        capturedPackets = 0
        session = LiveSession()
        capture.end()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func ingest(_ data: Data, at now: Date) {
        lastPacket = parseHeartRateMeasurement(data: data)
        lastPacketHex = data.map { String(format: "%02x", $0) }.joined(separator: " ")
        guard let snapshot = session.ingest(data: data, atSecs: now.timeIntervalSince1970) else { return }
        if let smoothed = snapshot.bpm.map(Int.init) {
            bpm = smoothed
            history.append(HRPoint(at: now, bpm: smoothed))
            history.removeAll { now.timeIntervalSince($0.at) > Self.chartWindow }
        }
        hrv = snapshot.hrv
    }
}

extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            if !reconnectToRememberedStrap() { phase = .idle }
        case .poweredOff:
            phase = .unavailable("Bluetooth is off.")
        case .unauthorized:
            phase = .unavailable("Nadi needs Bluetooth permission. Allow it in Settings.")
        case .unsupported:
            phase = .unavailable("This device has no Bluetooth. The simulator cannot connect to a strap.")
        default:
            phase = .unavailable("Bluetooth is starting up.")
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name
        let services = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []
        let looksLikeStrap = services.contains(Self.heartRateService)
            || services.contains(Self.whoop4Service)
            || name?.localizedCaseInsensitiveContains("whoop") == true
        guard looksLikeStrap else { return }
        upsert(peripheral, name: name, rssi: RSSI.intValue)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        phase = .connected(peripheral.name ?? "Strap")
        UserDefaults.standard.set(peripheral.identifier.uuidString, forKey: Self.rememberedStrapKey)
        capture.begin()
        UIApplication.shared.isIdleTimerDisabled = true
        captureURL = capture.fileURL
        peripheral.discoverServices([Self.heartRateService, Self.batteryService, Self.whoop4Service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        strapWentAway(error)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        strapWentAway(error)
    }

    private func strapWentAway(_ error: Error?) {
        // A remembered strap is reconnected to, so its readings stay; a forgotten one is cleared.
        if UserDefaults.standard.string(forKey: Self.rememberedStrapKey) == nil {
            resetReadings()
            phase = .idle
            return
        }
        connectionLost(error)
        if !reconnectToRememberedStrap() {
            resetReadings()
            phase = .idle
        }
    }
}

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] {
            // Every characteristic of the WHOOP service, since Nadi only listens to them and records what arrives.
            let wanted = service.uuid == Self.whoop4Service ? nil : [Self.heartRateMeasurement, Self.batteryLevel]
            peripheral.discoverCharacteristics(wanted, for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for characteristic in service.characteristics ?? [] {
            switch characteristic.uuid {
            case Self.heartRateMeasurement:
                peripheral.setNotifyValue(true, for: characteristic)
            case Self.batteryLevel:
                batteryCharacteristic = characteristic
                peripheral.readValue(for: characteristic)
                peripheral.setNotifyValue(true, for: characteristic)
            default:
                if service.uuid == Self.whoop4Service, characteristic.properties.contains(.notify) {
                    peripheral.setNotifyValue(true, for: characteristic)
                }
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        if error == nil { rssi = RSSI.intValue }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        receive(characteristic: characteristic.uuid, data: data, at: Date())
    }
}
