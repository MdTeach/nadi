import Combine
import Foundation
import NadiSDK

/// Learns the resting heart rate from each day's lowest five minutes.
final class RestingHeartRateStore: ObservableObject {
    private struct Day: Codable {
        var lowest: Double
        var recordedSecs: Double
    }

    private static let key = "restingDays"
    private static let keptDays = 14
    private static let checkInterval: TimeInterval = 30
    private static let minimumSpan: TimeInterval = 285
    /// Most of the five minutes must have readings, so a patchy connection does not set the low.
    private static let minimumReadings = 240

    @Published private(set) var bpm: Int?

    private var days: [String: Day] = [:]
    private var checkedAt = Date.distantPast
    private var feed: AnyCancellable?

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key) {
            days = (try? JSONDecoder().decode([String: Day].self, from: data)) ?? [:]
        }
        bpm = estimate()
    }

    func attach(to ble: BLEManager) {
        feed = ble.$history.sink { [weak self, weak ble] history in
            guard ble?.isMock == false else { return }
            self?.observe(history)
        }
    }

    private func observe(_ history: [HRPoint]) {
        guard
            let first = history.first, let last = history.last,
            last.at.timeIntervalSince(checkedAt) >= Self.checkInterval
        else { return }
        checkedAt = last.at
        guard history.count >= Self.minimumReadings, last.at.timeIntervalSince(first.at) >= Self.minimumSpan
        else { return }

        let mean = Double(history.map(\.bpm).reduce(0, +)) / Double(history.count)
        let key = last.at.formatted(.iso8601.year().month().day())
        var day = days[key] ?? Day(lowest: mean, recordedSecs: 0)
        day.lowest = min(day.lowest, mean)
        day.recordedSecs += Self.checkInterval
        days[key] = day
        for old in days.keys.sorted().dropLast(Self.keptDays) { days[old] = nil }
        if let data = try? JSONEncoder().encode(days) { UserDefaults.standard.set(data, forKey: Self.key) }
        let updated = estimate()
        if updated != bpm { bpm = updated }
    }

    private func estimate() -> Int? {
        restingHeartRate(days: days.values.map { DailyLow(lowestBpm: $0.lowest, recordedSecs: $0.recordedSecs) })
            .map(Int.init)
    }
}
