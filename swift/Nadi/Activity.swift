import Combine
import Foundation
import NadiSDK

enum ActivityKind: String, Codable, CaseIterable, Identifiable {
    case running, walking, bodybuilding, tableTennis

    var id: String { rawValue }

    var title: String {
        switch self {
        case .running: "Running"
        case .walking: "Walking"
        case .bodybuilding: "Bodybuilding"
        case .tableTennis: "Table tennis"
        }
    }

    var symbol: String {
        switch self {
        case .running: "figure.run"
        case .walking: "figure.walk"
        case .bodybuilding: "dumbbell.fill"
        case .tableTennis: "figure.table.tennis"
        }
    }
}

struct Activity: Codable, Identifiable, Hashable {
    struct Sample: Codable, Hashable {
        /// Seconds of recorded time since the activity started; paused time is left out.
        let t: Double
        let bpm: Int
    }

    let id: UUID
    let kind: ActivityKind
    let start: Date
    let end: Date
    /// Recorded time, without pauses.
    let duration: TimeInterval
    let samples: [Sample]

    func summary(maxHeartRate: Int) -> ActivitySummary {
        summarizeActivity(
            samples: samples.map { HrSample(atSecs: $0.t, bpm: UInt16(clamping: $0.bpm)) },
            maxBpm: UInt16(clamping: maxHeartRate)
        )
    }
}

/// Keeps finished activities as one JSON file each in Application Support/activities.
final class ActivityStore: ObservableObject {
    private static let directoryName = "activities"

    @Published private(set) var activities: [Activity] = []

    private let directory: URL?

    init() {
        let manager = FileManager.default
        #if DEBUG
        if SampleData.requested {
            directory = nil
            activities = SampleData.activities
            return
        }
        #endif
        directory = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent(Self.directoryName, isDirectory: true)
        guard let directory, let files = try? manager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        else { return }
        let decoder = JSONDecoder()
        activities = files
            .filter { $0.pathExtension == "json" }
            .compactMap { try? decoder.decode(Activity.self, from: Data(contentsOf: $0)) }
            .sorted { $0.start > $1.start }
    }

    func activities(on day: Date, calendar: Calendar = .current) -> [Activity] {
        activities.filter { calendar.isDate($0.start, inSameDayAs: day) }
    }

    func activity(id: UUID) -> Activity? {
        activities.first { $0.id == id }
    }

    func add(_ activity: Activity) {
        activities.insert(activity, at: 0)
        guard let url = fileURL(for: activity.id), let directory else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? JSONEncoder().encode(activity).write(to: url, options: .atomic)
    }

    func delete(_ activity: Activity) {
        activities.removeAll { $0.id == activity.id }
        if let url = fileURL(for: activity.id) { try? FileManager.default.removeItem(at: url) }
    }

    private func fileURL(for id: UUID) -> URL? {
        directory?.appendingPathComponent("\(id.uuidString).json")
    }
}

/// Records the activity in progress from the strap's smoothed heart rate.
final class ActivityRecorder: ObservableObject {
    struct Recording: Codable {
        let kind: ActivityKind
        let startedAt: Date
        var samples: [Activity.Sample] = []
        var pausedAt: Date?
        var pausedTotal: TimeInterval = 0

        var isPaused: Bool { pausedAt != nil }

        func elapsed(at now: Date = Date()) -> TimeInterval {
            let until = pausedAt ?? now
            return max(0, until.timeIntervalSince(startedAt) - pausedTotal)
        }
    }

    private static let fileName = "recording.json"
    private static let saveEverySamples = 10

    /// Saved to disk as it grows, so an activity survives the app being closed.
    @Published private(set) var recording: Recording?

    private var feed: AnyCancellable?
    private let fileURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
        .appendingPathComponent(ActivityRecorder.fileName)

    init() {
        if let fileURL, let data = try? Data(contentsOf: fileURL) {
            recording = try? JSONDecoder().decode(Recording.self, from: data)
        }
    }

    func attach(to ble: BLEManager) {
        feed = ble.$history
            .compactMap(\.last)
            .removeDuplicates { $0.at == $1.at }
            .sink { [weak self] point in self?.record(bpm: point.bpm) }
    }

    func start(_ kind: ActivityKind) {
        recording = Recording(kind: kind, startedAt: Date())
        save()
    }

    func togglePause() {
        guard var current = recording else { return }
        if let pausedAt = current.pausedAt {
            current.pausedTotal += Date().timeIntervalSince(pausedAt)
            current.pausedAt = nil
        } else {
            current.pausedAt = Date()
        }
        recording = current
        save()
    }

    /// Ends the recording and returns it as a finished activity.
    func finish() -> Activity? {
        guard let current = recording else { return nil }
        discard()
        let now = Date()
        return Activity(
            id: UUID(),
            kind: current.kind,
            start: current.startedAt,
            end: now,
            duration: current.elapsed(at: now),
            samples: current.samples
        )
    }

    func discard() {
        recording = nil
        if let fileURL { try? FileManager.default.removeItem(at: fileURL) }
    }

    private func save() {
        guard let fileURL, let recording, let data = try? JSONEncoder().encode(recording) else { return }
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: fileURL, options: .atomic)
    }

    private func record(bpm: Int) {
        guard var current = recording, !current.isPaused else { return }
        current.samples.append(Activity.Sample(t: current.elapsed(), bpm: bpm))
        recording = current
        if current.samples.count % Self.saveEverySamples == 0 { save() }
    }
}
