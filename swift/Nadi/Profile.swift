import Foundation
import NadiSDK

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

    var maxHeartRate: Int {
        measuredMaxHeartRate ?? Int(estimateMaxHeartRate(ageYears: UInt32(max(age, 0))))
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
