import Charts
import NadiSDK
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var ble: BLEManager

    var body: some View {
        NavigationStack {
            Group {
                switch ble.phase {
                case .unavailable(let reason):
                    ContentUnavailableView("Bluetooth unavailable", systemImage: "antenna.radiowaves.left.and.right.slash", description: Text(reason))
                case .idle, .scanning:
                    StrapListView()
                case .connecting(let name):
                    ProgressView("Connecting to \(name)…")
                case .connected(let name):
                    LiveView(strapName: name)
                }
            }
            .navigationTitle("Nadi")
        }
    }
}

private struct StrapListView: View {
    @EnvironmentObject private var ble: BLEManager

    var body: some View {
        List {
            Section {
                ForEach(ble.straps) { strap in
                    Button {
                        ble.connect(strap)
                    } label: {
                        HStack {
                            Text(strap.name)
                            Spacer()
                            if strap.rssi != 0 {
                                Text("\(strap.rssi) dBm")
                                    .font(.footnote.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } header: {
                Text("Straps nearby")
            } footer: {
                if ble.straps.isEmpty {
                    Text(ble.phase == .scanning
                        ? "Looking for straps. Keep the strap on your wrist and close to the phone."
                        : "Tap Scan to look for your strap.")
                }
            }
        }
        .toolbar {
            Button(ble.phase == .scanning ? "Scanning…" : "Scan") { ble.scan() }
                .disabled(ble.phase == .scanning)
        }
    }
}

private struct LiveView: View {
    @EnvironmentObject private var ble: BLEManager
    let strapName: String

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 4) {
                    Text(ble.bpm.map(String.init) ?? "--")
                        .font(.system(size: 96, weight: .bold, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                    Text("beats per minute")
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 24)

                Chart(ble.history) { point in
                    LineMark(x: .value("Time", point.at), y: .value("Heart rate", point.bpm))
                        .interpolationMethod(.monotone)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 160)

                Grid(horizontalSpacing: 16, verticalSpacing: 16) {
                    GridRow {
                        Tile(title: "HRV (RMSSD)", value: ble.hrv.map { String(format: "%.0f ms", $0.rmssd) })
                        Tile(title: "SDNN", value: ble.hrv.map { String(format: "%.0f ms", $0.sdnn) })
                    }
                    GridRow {
                        Tile(title: "Beats used", value: ble.hrv.map { "\($0.beatsUsed) of \($0.beatsSeen)" })
                        Tile(title: "Battery", value: ble.battery.map { "\($0)%" })
                    }
                }

                PacketInspector()

                if ble.hrv == nil {
                    Text("HRV appears after about 20 clean beats. Sit still for a steadier reading.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { Text(strapName).font(.headline) }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Disconnect", role: .destructive) { ble.disconnect() }
            }
        }
    }
}

private struct PacketInspector: View {
    @EnvironmentObject private var ble: BLEManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Raw packet")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(ble.lastPacketHex ?? "--")
                .font(.callout.monospaced())
                .textSelection(.enabled)
            if let packet = ble.lastPacket {
                Text(summary(of: packet))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("\(ble.capturedPackets) packets recorded")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                if let url = ble.captureURL {
                    ShareLink("Export", item: url)
                        .font(.footnote)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
    }

    private func summary(of packet: HeartRateMeasurement) -> String {
        let contact =
            switch packet.sensorContact {
            case .notSupported: "contact n/a"
            case .notDetected: "no contact"
            case .detected: "contact"
            }
        let rate = packet.bpmIsU16 ? "u16" : "u8"
        let intervals =
            packet.rrPresent
            ? packet.rrIntervalsMs.map { String(format: "%.0f", $0) }.joined(separator: ", ") + " ms"
            : "absent"
        return "\(packet.bpm) bpm (\(rate)) · \(contact) · R-R: \(intervals)"
    }
}

private struct Tile: View {
    let title: String
    let value: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(value ?? "--")
                .font(.title2.weight(.semibold).monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
    }
}
