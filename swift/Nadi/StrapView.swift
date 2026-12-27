import Charts
import NadiSDK
import SwiftUI

/// The strap itself: finding and connecting one, and its raw live readings once connected.
struct StrapView: View {
    @EnvironmentObject private var ble: BLEManager

    var body: some View {
        ZStack {
            AuroraBackground()
            #if DEBUG
            if LiveReadings.launchedWithSample {
                LiveScreen(readings: .sample, disconnect: {})
            } else {
                phaseView
            }
            #else
            phaseView
            #endif
        }
        .navigationTitle("Strap")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    @ViewBuilder private var phaseView: some View {
        switch ble.phase {
        case .unavailable(let reason):
            ContentUnavailableView(
                "Bluetooth unavailable",
                systemImage: "antenna.radiowaves.left.and.right.slash",
                description: Text(reason)
            )
        case .idle, .scanning:
            StrapListView()
        case .connecting(let name):
            if ble.lastReading == nil && ble.history.isEmpty {
                VStack(spacing: 20) {
                    ProgressView("Connecting to \(name)…")
                    Button("Forget this strap", action: ble.disconnect)
                }
            } else {
                LiveView(strapName: name, status: "Reconnecting… showing the last readings")
            }
        case .connected(let name):
            LiveView(strapName: name, status: "Connected · live")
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
        .scrollContentBackground(.hidden)
        .toolbar {
            Button(ble.phase == .scanning ? "Scanning…" : "Scan") { ble.scan() }
                .disabled(ble.phase == .scanning)
        }
    }
}

/// Everything the live screen draws, so it can be shown without a strap.
struct LiveReadings {
    var strapName: String
    var bpm: Int?
    var history: [HRPoint]
    var hrv: HrvResult?
    var battery: Int?
    var lastPacket: HeartRateMeasurement?
    var lastPacketHex: String?
    var capturedPackets: Int
    var captureURL: URL?
    var status = "Connected · live"
    /// Why and when the strap last dropped, for telling a weak link from a refused pairing.
    var dropNote: String?
}

private struct LiveView: View {
    @EnvironmentObject private var ble: BLEManager
    let strapName: String
    let status: String

    var body: some View {
        LiveScreen(
            readings: LiveReadings(
                strapName: strapName,
                bpm: ble.bpm ?? ble.lastReading?.bpm,
                history: ble.history,
                hrv: ble.hrv,
                battery: ble.battery ?? ble.lastReading?.battery,
                lastPacket: ble.lastPacket,
                lastPacketHex: ble.lastPacketHex,
                capturedPackets: ble.capturedPackets,
                captureURL: ble.captureURL,
                status: status,
                dropNote: ble.lastDrop.map { "Dropped \(ble.dropCount) time\(ble.dropCount == 1 ? "" : "s") since launch. Last: \($0)" }
            ),
            disconnect: ble.disconnect
        )
    }
}

struct LiveScreen: View {
    let readings: LiveReadings
    let disconnect: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                chartCard
                tiles
                hrvNote
                if let dropNote = readings.dropNote {
                    Text(dropNote).font(.footnote).foregroundStyle(Theme.lowBattery)
                }
                PacketInspector(readings: readings)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .foregroundStyle(Theme.paper)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(readings.strapName).font(.headline)
                Text(readings.status).font(.footnote).foregroundStyle(Theme.muted)
            }
            Spacer()
            Button("Forget", action: disconnect)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .overlay(Capsule().stroke(Theme.paper, lineWidth: 1))
        }
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(readings.bpm.map(String.init) ?? "--")
                        .font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                    Text("bpm").font(.headline.weight(.medium)).foregroundStyle(Theme.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("10 s median")
                    if let range { Text("range \(range.lowerBound) to \(range.upperBound)") }
                }
                .font(.caption)
                .foregroundStyle(Theme.muted)
            }

            Chart(readings.history) { point in
                LineMark(x: .value("Time", point.at), y: .value("Heart rate", point.bpm))
                    .interpolationMethod(.monotone)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(Theme.waterOnInk)
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .trailing) { _ in
                    AxisGridLine().foregroundStyle(Theme.paper.opacity(0.16))
                    AxisValueLabel().font(.caption.monospaced()).foregroundStyle(Theme.muted)
                }
            }
            .frame(height: 220)
            .accessibilityLabel("Heart rate over the last five minutes")

            HStack {
                Text("5 min ago")
                Spacer()
                Text("now")
            }
            .font(.caption.monospaced())
            .foregroundStyle(Theme.muted)
        }
        .padding(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.hairline, lineWidth: 1))
    }

    private var tiles: some View {
        let hrv = readings.hrv
        return Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            GridRow {
                Tile(title: "RMSSD", value: hrv.map { String(format: "%.0f", $0.rmssd) }, unit: "ms")
                Tile(title: "SDNN", value: hrv.map { String(format: "%.0f", $0.sdnn) }, unit: "ms")
                Tile(title: "Mean NN", value: hrv.map { String(format: "%.0f", $0.meanNn) }, unit: "ms")
            }
            GridRow {
                Tile(title: "Beats used", value: hrv.map { "\($0.beatsUsed)" }, unit: hrv.map { "of \($0.beatsSeen)" })
                Tile(
                    title: "Last R-R",
                    value: readings.lastPacket?.rrIntervalsMs.last.map { String(format: "%.0f", $0) },
                    unit: "ms"
                )
                Tile(title: "Battery", value: readings.battery.map(String.init), unit: "%")
            }
        }
    }

    private var hrvNote: some View {
        Group {
            if let hrv = readings.hrv {
                let dropped = hrv.beatsSeen - hrv.beatsUsed
                Text("HRV is an estimate: \(dropped) of the last \(hrv.beatsSeen) beats were filtered out as implausible.")
            } else {
                Text("HRV appears after about 20 clean beats. Sit still for a steadier reading.")
            }
        }
        .font(.footnote)
        .foregroundStyle(Theme.muted)
    }

    private var range: ClosedRange<Int>? {
        let values = readings.history.map(\.bpm)
        guard let low = values.min(), let high = values.max() else { return nil }
        return low...high
    }
}

private struct PacketInspector: View {
    let readings: LiveReadings

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(readings.lastPacketHex ?? "--")
                    .font(.title3.monospaced())
                    .textSelection(.enabled)
                Spacer()
                Text("0x2A37").font(.caption.monospaced()).foregroundStyle(Theme.mutedOnPaper)
            }
            if let packet = readings.lastPacket {
                Text(summary(of: packet))
                    .font(.caption.monospaced())
                    .foregroundStyle(Theme.mutedOnPaper)
            }
            HStack {
                Text("\(readings.capturedPackets) packets recorded")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(Theme.mutedOnPaper)
                Spacer()
                if let url = readings.captureURL {
                    ShareLink("Export", item: url)
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .overlay(Capsule().stroke(Theme.ink, lineWidth: 1))
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .tint(Theme.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 12))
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
        return "\(packet.bpm) bpm (\(rate)) · \(contact) · R-R \(intervals)"
    }
}

private struct Tile: View {
    let title: String
    let value: String?
    let unit: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(Theme.muted)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value ?? "--")
                    .font(.system(size: 24, weight: .semibold, design: .rounded).monospacedDigit())
                if value != nil, let unit {
                    Text(unit).font(.footnote.weight(.medium))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.hairline, lineWidth: 1))
    }
}
