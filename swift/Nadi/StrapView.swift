import Charts
import NadiSDK
import SwiftUI

/// The strap as a device: whether it is connected, charged and sending a clean signal.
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
        .foregroundStyle(Theme.paper)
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
                LiveView(strapName: name, isLive: false)
            }
        case .connected(let name):
            LiveView(strapName: name, isLive: true)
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

/// Everything the strap screen draws, so it can be shown without a strap.
struct LiveReadings {
    var strapName: String
    var bpm: Int?
    var history: [HRPoint]
    var hrv: HrvResult?
    var battery: Int?
    var batteryAt: Date?
    var charging = false
    var lastPacket: HeartRateMeasurement?
    var lastPacketHex: String?
    var capturedPackets: Int
    var captureURL: URL?
    var isLive = true
    var lastDataAt: Date?
    var rssi: Int?
    var strapID: UUID?
    var dropCount = 0
    /// When and why the strap last dropped, for telling a weak link from a refused pairing.
    var lastDrop: String?
}

private struct LiveView: View {
    @EnvironmentObject private var ble: BLEManager
    let strapName: String
    let isLive: Bool

    var body: some View {
        LiveScreen(
            readings: LiveReadings(
                strapName: strapName,
                bpm: ble.bpm ?? ble.lastReading?.bpm,
                history: ble.history,
                hrv: ble.hrv,
                battery: ble.battery ?? ble.lastReading?.battery,
                batteryAt: ble.batteryAt ?? ble.lastReading?.batteryAt,
                charging: ble.charging == true,
                lastPacket: ble.lastPacket,
                lastPacketHex: ble.lastPacketHex,
                capturedPackets: ble.capturedPackets,
                captureURL: ble.captureURL,
                isLive: isLive,
                lastDataAt: ble.heartRateAt ?? ble.lastReading?.at,
                rssi: ble.rssi,
                strapID: ble.strapID,
                dropCount: ble.dropCount,
                lastDrop: ble.lastDrop
            ),
            disconnect: ble.disconnect
        )
    }
}

/// A plain-word grade with the figure behind it.
private struct Grade {
    enum Level {
        case good, fair, poor

        var colour: Color {
            switch self {
            case .good: Theme.good
            case .fair: Theme.zone(4)
            case .poor: Theme.zone(5)
            }
        }
    }

    private static let goodBeatShare = 0.95
    private static let fairBeatShare = 0.80
    private static let strongRssi = -65
    private static let fairRssi = -80

    let level: Level
    let word: String
    let detail: String

    /// The share of recent beats that passed the filter in `clean_rr`.
    static func heartSignal(_ hrv: HrvResult) -> Grade? {
        guard hrv.beatsSeen > 0 else { return nil }
        let share = Double(hrv.beatsUsed) / Double(hrv.beatsSeen)
        let detail = "\(hrv.beatsUsed) of \(hrv.beatsSeen) beats"
        if share >= goodBeatShare { return Grade(level: .good, word: "Good", detail: detail) }
        if share >= fairBeatShare { return Grade(level: .fair, word: "Fair", detail: detail) }
        return Grade(level: .poor, word: "Poor", detail: detail)
    }

    static func bluetooth(_ rssi: Int) -> Grade {
        let detail = "\(rssi) dBm"
        if rssi >= strongRssi { return Grade(level: .good, word: "Strong", detail: detail) }
        if rssi >= fairRssi { return Grade(level: .fair, word: "Fair", detail: detail) }
        return Grade(level: .poor, word: "Weak", detail: detail)
    }
}

struct LiveScreen: View {
    let readings: LiveReadings
    let disconnect: () -> Void

    @State private var showingDiagnostics = false
    @State private var confirmingForget = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                overview
                section("Device health") { health }
                section("Live sensor") { sensor }
                section("Device") { device }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
        .foregroundStyle(Theme.paper)
        .confirmationDialog("Forget this strap?", isPresented: $confirmingForget, titleVisibility: .visible) {
            Button("Forget", role: .destructive, action: disconnect)
        } message: {
            Text("Nadi stops reconnecting to it. Your recorded activities are kept.")
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            CapsLabel(title).padding(.leading, 2)
            content()
        }
    }

    private var overview: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                StrapArt(live: readings.isLive)
                VStack(alignment: .leading, spacing: 6) {
                    Text(readings.strapName).font(.system(size: 22, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let sync = Sync(readings: readings, now: context.date)
                        HStack(spacing: 7) {
                            Circle().fill(sync.colour).frame(width: 8, height: 8)
                            Text(sync.headline)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(readings.isLive ? sync.colour : Theme.secondary)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            VStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Battery").font(.system(size: 14)).foregroundStyle(Theme.secondary)
                    if readings.charging {
                        Label("Charging", systemImage: "bolt.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.good)
                            .padding(.leading, 4)
                    }
                    Spacer()
                    Text(readings.battery.map(String.init) ?? "--").font(Theme.rounded(24))
                    Text("%").font(.system(size: 14)).foregroundStyle(Theme.secondary).padding(.leading, -5)
                }
                GeometryReader { geometry in
                    let low = (readings.battery ?? 100) <= StrapStatus.lowBatteryPercent
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.paper.opacity(0.10))
                        Capsule().fill(readings.charging ? Theme.good : low ? Theme.lowBattery : Theme.paper)
                            .frame(width: geometry.size.width * Double(readings.battery ?? 0) / 100)
                    }
                }
                .frame(height: 8)
                if let batteryAt = readings.batteryAt {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text("Reported by the strap \(Freshness.age(of: batteryAt, at: context.date))")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
        .padding(18)
        .glassCard(radius: 20)
    }

    private var health: some View {
        VStack(spacing: 0) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let sync = Sync(readings: readings, now: context.date)
                InfoRow(label: "Sync", grade: sync.grade, placeholder: sync.detail)
            }
            InfoRow(label: "Heart signal", grade: readings.hrv.flatMap(Grade.heartSignal), placeholder: "Measuring…")
            InfoRow(
                label: "Bluetooth", grade: readings.rssi.map(Grade.bluetooth),
                placeholder: readings.isLive ? "Measuring…" : "Not connected", last: true)
        }
        .padding(.horizontal, 18)
        .glassCard()
    }

    private var sensor: some View {
        HStack(spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(readings.bpm.map(String.init) ?? "--")
                    .font(.system(size: 34, weight: .regular, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
                Text("bpm").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.secondary)
            }
            .opacity(readings.isLive ? 1 : 0.5)
            Spacer(minLength: 0)
            Sparkline(history: readings.history)
                .frame(width: 160, height: 56)
                .opacity(readings.isLive ? 1 : 0.5)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .glassCard()
        .accessibilityElement(children: .combine)
    }

    private var device: some View {
        VStack(spacing: 0) {
            InfoRow(label: "Model", value: readings.strapName)
            if let id = readings.strapID {
                InfoRow(label: "Device ID", value: "…" + id.uuidString.suffix(4))
            }
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showingDiagnostics.toggle() }
            } label: {
                HStack {
                    Text("Diagnostics").font(.system(size: 15, weight: .medium))
                    Spacer()
                    if !showingDiagnostics {
                        Text("HRV, raw packets").font(.system(size: 14)).foregroundStyle(Theme.secondary)
                    }
                    Image(systemName: showingDiagnostics ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                }
                .frame(minHeight: 46)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            divider
            if showingDiagnostics {
                Diagnostics(readings: readings)
            }
            Button {
                confirmingForget = true
            } label: {
                Text("Forget this strap")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.destructive)
                    .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .glassCard()
    }

    private var divider: some View {
        Rectangle().fill(Theme.divider).frame(height: 1)
    }

}

/// Whether the strap's data is current, in the words the strap screen uses.
private struct Sync {
    let headline: String
    let colour: Color
    /// Nil while there is nothing to grade: the strap is away or has sent nothing yet.
    let grade: Grade?
    let detail: String

    init(readings: LiveReadings, now: Date) {
        let last = readings.lastDataAt.map { "last data \(Freshness.age(of: $0, at: now))" } ?? "no data yet"
        detail = last.prefix(1).uppercased() + last.dropFirst()
        guard readings.isLive else {
            headline = "Reconnecting…"
            colour = Theme.muted
            grade = nil
            return
        }
        guard let at = readings.lastDataAt else {
            headline = "Connected · waiting for data"
            colour = Theme.muted
            grade = nil
            return
        }
        if now.timeIntervalSince(at) < Freshness.liveWithin {
            headline = "Connected · up to date"
            colour = Theme.good
            grade = Grade(level: .good, word: "Up to date", detail: "live")
        } else {
            headline = "Connected · lagging"
            colour = Grade.Level.fair.colour
            grade = Grade(level: .fair, word: "Lagging", detail: last)
        }
    }
}

private struct InfoRow: View {
    let label: String
    var value: String?
    var grade: Grade?
    var placeholder = ""
    var last = false

    var body: some View {
        HStack(spacing: 7) {
            Text(label).font(.system(size: 15)).foregroundStyle(Theme.secondary)
            Spacer(minLength: 8)
            if let grade {
                Circle().fill(grade.level.colour).frame(width: 7, height: 7)
                (Text(grade.word).fontWeight(.semibold) + Text(" · \(grade.detail)").foregroundColor(Theme.secondary))
                    .font(Theme.rounded(15, .regular))
            } else {
                Text(value ?? placeholder)
                    .font(Theme.rounded(15, .semibold))
                    .foregroundStyle(value == nil ? Theme.secondary : Theme.paper)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(minHeight: 46)
        .overlay(alignment: .bottom) {
            if !last { Rectangle().fill(Theme.divider).frame(height: 1) }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The last five minutes of heart rate, small and without axes.
private struct Sparkline: View {
    let history: [HRPoint]

    var body: some View {
        let low = Double((history.map(\.bpm).min() ?? 60) - 6)
        let high = Double((history.map(\.bpm).max() ?? 120) + 4)
        Chart(history) { point in
            AreaMark(
                x: .value("Time", point.at),
                yStart: .value("Floor", low),
                yEnd: .value("Heart rate", Double(point.bpm))
            )
            .interpolationMethod(.monotone)
            .foregroundStyle(
                LinearGradient(
                    colors: [Theme.waterOnInk.opacity(0.30), Theme.waterOnInk.opacity(0)],
                    startPoint: .top, endPoint: .bottom))
            LineMark(x: .value("Time", point.at), y: .value("Heart rate", Double(point.bpm)))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))
                .foregroundStyle(Theme.waterOnInk)
        }
        .chartYScale(domain: low...high)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .accessibilityLabel("Heart rate over the last five minutes")
    }
}

/// A band with its sensor pod, seen from the side.
private struct StrapArt: View {
    let live: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24).stroke(Theme.paper.opacity(0.22), lineWidth: 11)
                .frame(width: 48, height: 74)
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(hex: 0x1B242E))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.paper.opacity(0.55), lineWidth: 1.5))
                .overlay {
                    VStack(spacing: 7) {
                        Circle().fill(live ? Theme.good : Theme.muted).frame(width: 5, height: 5)
                        Circle().fill((live ? Theme.good : Theme.muted).opacity(0.45)).frame(width: 5, height: 5)
                    }
                }
                .frame(width: 24, height: 36)
                .offset(x: -23)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(hex: 0x1B242E))
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.paper.opacity(0.4), lineWidth: 1.5))
                .frame(width: 12, height: 16)
                .offset(x: 24)
        }
        .frame(width: 76, height: 84)
        .accessibilityHidden(true)
    }
}

/// The figures for checking Nadi itself: variability, the newest raw packet, and dropped connections.
private struct Diagnostics: View {
    let readings: LiveReadings

    var body: some View {
        VStack(spacing: 0) {
            block { variability }
            block { packet }
            if let lastDrop = readings.lastDrop {
                block {
                    Text("Connection drops").font(.system(size: 14, weight: .semibold))
                    Text("\(readings.dropCount) since launch · last \(lastDrop)")
                        .font(Theme.rounded(13, .regular))
                        .foregroundStyle(Theme.secondary)
                }
            }
        }
    }

    private func block(@ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 16)
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.divider).frame(height: 1) }
    }

    @ViewBuilder private var variability: some View {
        let hrv = readings.hrv
        HStack {
            Text("Heart rate variability").font(.system(size: 14, weight: .semibold))
            Spacer()
            Text("Estimate")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.secondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .overlay(Capsule().stroke(Theme.divider, lineWidth: 1))
        }
        HStack(spacing: 0) {
            figure("RMSSD", hrv?.rmssd, first: true)
            figure("SDNN", hrv?.sdnn)
            figure("Mean NN", hrv?.meanNn)
        }
        if let hrv {
            let beat = readings.lastPacket?.rrIntervalsMs.last.map { String(format: " · last beat %.0f ms", $0) } ?? ""
            Text("\(hrv.beatsUsed) of \(hrv.beatsSeen) beats used\(beat)")
                .font(Theme.rounded(13, .regular))
                .foregroundStyle(Theme.secondary)
        } else {
            Text("Appears after about 20 clean beats. Sit still for a steadier reading.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondary)
        }
    }

    private func figure(_ label: String, _ value: Double?, first: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            CapsLabel(label)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value.map { String(format: "%.0f", $0) } ?? "--").font(Theme.rounded(26))
                Text("ms").font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, first ? 0 : 14)
        .overlay(alignment: .leading) {
            if !first { Rectangle().fill(Theme.divider).frame(width: 1) }
        }
    }

    @ViewBuilder private var packet: some View {
        HStack {
            Text("Raw packet").font(.system(size: 14, weight: .semibold))
            Spacer()
            Text("0x2A37").font(.system(size: 12, design: .monospaced)).foregroundStyle(Theme.secondary)
        }
        Text(readings.lastPacketHex ?? "--")
            .font(.system(size: 19, design: .monospaced))
            .foregroundStyle(Theme.waterOnInk)
            .textSelection(.enabled)
        if let packet = readings.lastPacket {
            Text(summary(of: packet))
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Theme.secondary)
        }
        HStack {
            Text("\(readings.capturedPackets) packets recorded")
                .font(Theme.rounded(13, .regular))
                .foregroundStyle(Theme.secondary)
            Spacer()
            if let url = readings.captureURL {
                ShareLink("Export", item: url)
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 32)
                    .overlay(Capsule().stroke(Theme.paper.opacity(0.3), lineWidth: 1))
                    .frame(minHeight: 44)
            }
        }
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
