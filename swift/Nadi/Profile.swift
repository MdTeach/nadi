import Foundation
import NadiSDK

/// The two ends of the heart-rate scale that zones are cut from.
struct HeartRateRange: Equatable {
    let max: Int
    /// Nil until one is typed in or measured; zones are then shares of the maximum alone.
    let resting: Int?

    func zone(of bpm: Int) -> Int {
        Int(heartRateZone(bpm: UInt16(clamping: bpm), maxBpm: UInt16(clamping: max), restingBpm: restingBpm))
    }

    func summary(of samples: [Activity.Sample]) -> ActivitySummary {
        summarizeActivity(
            samples: samples.map { HrSample(atSecs: $0.t, bpm: UInt16(clamping: $0.bpm)) },
            maxBpm: UInt16(clamping: max), restingBpm: restingBpm)
    }

    private var restingBpm: UInt16? { resting.map { UInt16(clamping: $0) } }
}

struct Profile: Codable, Equatable {
    enum Gender: String, Codable, CaseIterable, Identifiable {
        case female, male, other

        var id: String { rawValue }
        var title: String { rawValue.capitalized }
    }

    var name: String
    var age: Int
    var gender: Gender
    var weightKg: Double
    var heightCm: Double
    /// A tested maximum heart rate, used instead of the age estimate.
    var measuredMaxHeartRate: Int?
    /// A known resting heart rate, used instead of the one Nadi measures.
    var knownRestingHeartRate: Int?

    var maxHeartRate: Int {
        measuredMaxHeartRate ?? Int(estimateMaxHeartRate(ageYears: UInt32(max(age, 0))))
    }

    func heartRateRange(measuredResting: Int?) -> HeartRateRange {
        HeartRateRange(max: maxHeartRate, resting: knownRestingHeartRate ?? measuredResting)
    }
}

/// Keeps the profile in UserDefaults; `nil` until the first-launch form is filled in.
final class ProfileStore: ObservableObject {
    private static let key = "profile"

    @Published private(set) var profile: Profile?

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key) {
            profile = try? JSONDecoder().decode(Profile.self, from: data)
        }
        #if DEBUG
        if profile == nil, SampleData.requested { profile = SampleData.profile }
        #endif
    }

    func save(_ profile: Profile) {
        self.profile = profile
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
