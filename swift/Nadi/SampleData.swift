#if DEBUG
import Foundation

/// A filled-in profile and a day of activities for viewing the app without a strap:
/// launch with `-NadiSampleData`. Nothing is written to disk.
enum SampleData {
    static var requested: Bool {
        ProcessInfo.processInfo.arguments.contains("-NadiSampleData")
    }

    static let profile = Profile(name: "Asha", age: 28, gender: .female, weightKg: 62, heightCm: 168)

    static var activities: [Activity] {
        let day = Calendar.current.startOfDay(for: Date())
        return [
            activity(.running, day: day, hour: 17, minute: 10, minutes: 54, base: 150, swing: 22),
            activity(.bodybuilding, day: day, hour: 12, minute: 30, minutes: 45, base: 116, swing: 20),
            activity(.walking, day: day, hour: 7, minute: 40, minutes: 32, base: 96, swing: 10),
            activity(.running, day: day.addingTimeInterval(-86_400), hour: 18, minute: 0, minutes: 40, base: 146, swing: 18),
        ]
    }

    private static func activity(
        _ kind: ActivityKind, day: Date, hour: Int, minute: Int, minutes: Int, base: Double, swing: Double
    ) -> Activity {
        let start = day.addingTimeInterval(Double(hour * 3600 + minute * 60))
        let duration = Double(minutes * 60)
        let samples = stride(from: 0.0, to: duration, by: 1).map { second -> Activity.Sample in
            let progress = second / duration
            let ramp = min(1, progress * 8) * min(1, (1 - progress) * 10)
            let wave = sin(second / 170) * 0.6 + sin(second / 47) * 0.4
            return Activity.Sample(t: second, bpm: Int(88 + (base - 88 + wave * swing) * ramp))
        }
        return Activity(
            id: UUID(), kind: kind, start: start, end: start.addingTimeInterval(duration),
            duration: duration, samples: samples)
    }
}
#endif
