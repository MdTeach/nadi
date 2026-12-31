import Charts
import NadiSDK
import SwiftUI

/// What the strap is doing, as the status pill shows it.
enum StrapStatus: Equatable {
    static let lowBatteryPercent = 20

    case live(bpm: Int?, battery: Int?, charging: Bool)
    case connecting
    case disconnected
}

/// How current the heart-rate data on screen is.
enum Freshness: Equatable {
    /// The strap sends about one packet a second; this many missed in a row counts as lagging.
    static let liveWithin: TimeInterval = 5

    case upToDate
    /// Connected, but nothing has arrived since this time.
    case lagging(since: Date)
    /// Connected, and no packet has arrived yet.
    case waiting
    case away(lastDataAt: Date?)

    init(isLive: Bool, lastDataAt: Date?, now: Date) {
        guard isLive else { self = .away(lastDataAt: lastDataAt); return }
        guard let lastDataAt else { self = .waiting; return }
        self = now.timeIntervalSince(lastDataAt) < Self.liveWithin ? .upToDate : .lagging(since: lastDataAt)
    }

    /// "12 s ago", "3 min ago", then a clock time.
    static func age(of date: Date, at now: Date) -> String {
        let seconds = Int(now.timeIntervalSince(date))
        switch seconds {
        case ..<5: return "just now"
        case ..<60: return "\(seconds) s ago"
        case ..<3600: return "\(seconds / 60) min ago"
        default:
            return Calendar.current.isDate(date, inSameDayAs: now)
                ? date.formatted(date: .omitted, time: .shortened)
                : date.formatted(date: .abbreviated, time: .shortened)
        }
    }
}

extension BLEManager {
    func freshness(at now: Date) -> Freshness {
        Freshness(isLive: isLive, lastDataAt: heartRateAt ?? lastReading?.at, now: now)
    }

    /// The strap being connected to or already connected.
    var strapName: String? {
        switch phase {
        case .connected(let name), .connecting(let name): name
        default: nil
        }
    }

    var isLive: Bool {
        if case .connected = phase { return true }
        return false
    }

    /// The last reading, when the strap is not live right now.
    var staleReading: LastReading? {
        isLive ? nil : lastReading
    }

    var status: StrapStatus {
        switch phase {
        case .connected: .live(bpm: bpm, battery: battery, charging: charging == true)
        case .connecting, .scanning: .connecting
        case .idle, .unavailable: .disconnected
        }
    }
}

struct StatusPill: View {
    let status: StrapStatus
    /// Shown dimmed while the strap is away, so the pill is never blank.
    var stale: LastReading?
    /// Set while the strap is connected but has stopped sending: how old the reading is.
    var laggingBy: String?

    var body: some View {
        HStack(spacing: 7) {
            switch status {
            case .live(let bpm, let battery, let charging):
                if laggingBy == nil {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.waterOnInk)
                        .symbolEffect(.pulse, options: .repeating)
                } else {
                    Image(systemName: "clock").font(.system(size: 11)).foregroundStyle(Theme.lowBattery)
                }
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(bpm.map(String.init) ?? "--").contentTransition(.numericText())
                    Text("bpm").fontWeight(.medium).foregroundStyle(Theme.secondary)
                    if let laggingBy {
                        Text("· \(laggingBy)").fontWeight(.medium).foregroundStyle(Theme.lowBattery)
                    }
                }
                .opacity(laggingBy == nil ? 1 : 0.7)
                if let battery {
                    let low = battery <= StrapStatus.lowBatteryPercent && !charging
                    Rectangle().fill(Theme.paper.opacity(0.18)).frame(width: 1, height: 14)
                    Image(systemName: charging ? "battery.100percent.bolt" : batterySymbol(battery))
                        .font(.system(size: 13))
                        .foregroundStyle(charging ? Theme.good : low ? Theme.lowBattery : Theme.paper)
                    Text(low ? "\(battery)% · Low" : "\(battery)%")
                        .accessibilityLabel(charging ? "\(battery)%, charging" : "\(battery)%")
                }
            case .connecting:
                ProgressView().controlSize(.mini).tint(Theme.paper)
                if let stale {
                    staleText(stale)
                } else {
                    Text("Connecting…").foregroundStyle(Theme.secondary)
                }
            case .disconnected:
                Image(systemName: "heart").font(.system(size: 11)).foregroundStyle(Theme.muted)
                if let stale {
                    staleText(stale)
                } else {
                    Text("Not connected").foregroundStyle(Theme.secondary)
                }
            }
        }
        .font(Theme.rounded(13, .semibold))
        .foregroundStyle(Theme.paper)
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 12)
        .frame(height: 32)
        .background(Theme.paper.opacity(0.06), in: Capsule())
        .overlay(Capsule().stroke(Theme.divider, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    /// "72 bpm · 14:02": the last reading and when it was taken.
    private func staleText(_ reading: LastReading) -> some View {
        let value = reading.bpm.map { "\($0) bpm" } ?? reading.battery.map { "\($0)%" } ?? reading.strapName
        return Text("\(value) · \(reading.at.formatted(date: .omitted, time: .shortened))")
            .foregroundStyle(Theme.secondary)
            .accessibilityLabel("Last reading \(value) at \(reading.at.formatted(date: .omitted, time: .shortened))")
    }

    private func batterySymbol(_ percent: Int) -> String {
        switch percent {
        case ..<13: "battery.0percent"
        case ..<38: "battery.25percent"
        case ..<63: "battery.50percent"
        case ..<88: "battery.75percent"
        default: "battery.100percent"
        }
    }
}

extension View {
    /// The translucent card every screen puts its content on.
    func glassCard(radius: CGFloat = 18) -> some View {
        background(Theme.card, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.cardBorder, lineWidth: 1))
    }
}

struct CapsLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10.5, weight: .semibold))
            .kerning(1.6)
            .foregroundStyle(Theme.secondary)
    }
}

/// Three figures in a row, such as average, peak and lowest heart rate.
struct StatRow: View {
    let items: [(label: String, value: Int?)]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(alignment: .leading, spacing: 6) {
                    CapsLabel(item.label)
                    Text(item.value.map(String.init) ?? "--")
                        .font(Theme.rounded(28))
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, index == 0 ? 0 : 16)
                .overlay(alignment: .leading) {
                    if index != 0 { Rectangle().fill(Theme.divider).frame(width: 1) }
                }
            }
        }
        .foregroundStyle(Theme.paper)
    }
}

/// A thin bar split by the time spent in each zone.
struct ZoneBar: View {
    let zoneSecs: [Double]
    var height: CGFloat = 7

    var body: some View {
        let total = zoneSecs.reduce(0, +)
        GeometryReader { geometry in
            HStack(spacing: 2) {
                if total > 0 {
                    ForEach(Array(zoneSecs.enumerated()), id: \.offset) { zone, secs in
                        if secs > 0 {
                            Capsule().fill(Theme.zone(zone))
                                .frame(width: max(height, (geometry.size.width - 10) * secs / total))
                        }
                    }
                } else {
                    Capsule().fill(Theme.paper.opacity(0.10))
                }
            }
            .frame(width: geometry.size.width, alignment: .leading)
            .clipped()
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

struct ActivityIcon: View {
    let kind: ActivityKind
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: kind.symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(Theme.paper)
            .frame(width: size, height: size)
            .background(Theme.paper.opacity(0.07), in: Circle())
            .overlay(Circle().stroke(Theme.divider, lineWidth: 1))
            .accessibilityHidden(true)
    }
}

/// Heart rate over an activity: a line with a fading fill, and both axes when `start` is given.
struct HeartChart: View {
    private static let maxPoints = 240
    private static let timeTickCount = 4

    let samples: [Activity.Sample]
    /// Labels recorded time and bpm along the edges.
    var showsAxes = false

    var body: some View {
        let points = thinned
        let low = Double((points.map(\.bpm).min() ?? 60) - 12)
        let high = Double((points.map(\.bpm).max() ?? 120) + 8)
        let first = points.first?.t ?? 0
        let last = max(points.last?.t ?? 1, first + 1)
        Chart(points, id: \.t) { point in
            AreaMark(
                x: .value("Time", point.t),
                yStart: .value("Floor", low),
                yEnd: .value("Heart rate", Double(point.bpm))
            )
            .interpolationMethod(.monotone)
            .foregroundStyle(
                LinearGradient(
                    colors: [Theme.waterOnInk.opacity(0.30), Theme.waterOnInk.opacity(0)],
                    startPoint: .top, endPoint: .bottom))
            LineMark(x: .value("Time", point.t), y: .value("Heart rate", Double(point.bpm)))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))
                .foregroundStyle(Theme.waterOnInk)
        }
        .chartYScale(domain: low...high)
        .chartXScale(domain: first...last)
        .chartXAxis {
            AxisMarks(values: timeTicks(from: first, to: last)) { value in
                AxisTick().foregroundStyle(Theme.paper.opacity(0.3))
                AxisValueLabel(anchor: value.index == Self.timeTickCount - 1 ? .topTrailing : .topLeading) {
                    if let seconds = value.as(Double.self) {
                        let clock = Format.clock(seconds)
                        Text("\(clock.hoursMinutes):\(clock.seconds)")
                    }
                }
                .font(.system(size: 10))
                .foregroundStyle(Theme.secondary)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine().foregroundStyle(Theme.paper.opacity(0.07))
                AxisValueLabel().font(.system(size: 10)).foregroundStyle(Theme.secondary)
            }
        }
        .chartXAxis(showsAxes ? .visible : .hidden)
        .chartYAxis(showsAxes ? .visible : .hidden)
        .accessibilityLabel("Heart rate over the activity")
    }

    private func timeTicks(from first: Double, to last: Double) -> [Double] {
        (0..<Self.timeTickCount).map { first + (last - first) * Double($0) / Double(Self.timeTickCount - 1) }
    }

    private var thinned: [Activity.Sample] {
        guard samples.count > Self.maxPoints else { return samples }
        let step = Int((Double(samples.count) / Double(Self.maxPoints)).rounded(.up))
        return stride(from: 0, to: samples.count, by: step).map { samples[$0] }
    }
}

enum Format {
    /// "62" for a whole number, "62.5" otherwise.
    static func number(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }

    /// "54 min", or "2 h 11 min" from an hour up.
    static func minutes(_ duration: TimeInterval) -> String {
        let total = Int((duration / 60).rounded())
        return total < 60 ? "\(total) min" : "\(total / 60) h \(total % 60) min"
    }

    /// "40 s", "3 min 20 s", or as `minutes` from an hour up.
    static func span(_ duration: TimeInterval) -> String {
        let total = Int(duration.rounded())
        if total < 60 { return "\(total) s" }
        if total >= 3600 { return minutes(duration) }
        return total % 60 == 0 ? "\(total / 60) min" : "\(total / 60) min \(total % 60) s"
    }

    /// Hours, minutes and seconds as "0:54:00".
    static func clock(_ duration: TimeInterval) -> (hoursMinutes: String, seconds: String) {
        let total = Int(duration.rounded())
        return (String(format: "%d:%02d", total / 3600, total / 60 % 60), String(format: "%02d", total % 60))
    }
}
