import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var profiles: ProfileStore
    @EnvironmentObject private var ble: BLEManager
    @EnvironmentObject private var resting: RestingHeartRateStore
    let profile: Profile

    @State private var editing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Profile").font(.system(size: 30, weight: .bold))
                    Spacer()
                    Button("Edit") { editing = true }
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 36)
                        .overlay(Capsule().stroke(Theme.hairline, lineWidth: 1))
                        .frame(minHeight: 44)
                }
                Card {
                    Row("Name", profile.name)
                    Row("Age", "\(profile.age)")
                    Row("Gender", profile.gender.title)
                    Row("Height", "\(Format.number(profile.heightCm)) cm")
                    Row("Weight", "\(Format.number(profile.weightKg)) kg", last: true)
                }
                CapsLabel("Heart rate").padding(.top, 4)
                Card {
                    Row(
                        "Max heart rate", "\(profile.maxHeartRate) bpm",
                        note: profile.measuredMaxHeartRate == nil ? "Estimated from age" : "Entered by you")
                    Row(
                        "Resting heart rate",
                        (profile.knownRestingHeartRate ?? resting.bpm).map { "\($0) bpm" } ?? "--",
                        note: restingNote, last: true)
                }
                CapsLabel("Strap").padding(.top, 4)
                NavigationLink(value: Route.strap) {
                    Card {
                        HStack {
                            Text(ble.strapName ?? "No strap").font(.system(size: 16, weight: .medium))
                            Spacer()
                            Text(strapStatus).font(Theme.rounded(14)).foregroundStyle(Theme.secondary)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.muted)
                        }
                        .padding(.vertical, 15)
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $editing) {
            ProfileForm(existing: profile, onCancel: { editing = false }) { updated in
                profiles.save(updated)
                editing = false
            }
        }
    }

    private var restingNote: String {
        if profile.knownRestingHeartRate != nil { return "Entered by you" }
        return resting.bpm == nil ? "Needs 3 hours of wear, best overnight" : "Lowest 5 minutes of the day"
    }

    private var strapStatus: String {
        switch ble.status {
        case .live(_, let battery, let charging):
            (battery.map { "Live · \($0)%" } ?? "Live") + (charging ? " · Charging" : "")
        case .connecting: "Connecting…"
        case .disconnected: "Not connected"
        }
    }
}

private struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .padding(.horizontal, 16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.cardBorder, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 18))
    }
}

private struct Row: View {
    let label: String
    let value: String
    var note: String?
    var last = false

    init(_ label: String, _ value: String, note: String? = nil, last: Bool = false) {
        self.label = label
        self.value = value
        self.note = note
        self.last = last
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 15)).foregroundStyle(Theme.secondary)
                if let note { Text(note).font(.system(size: 12)).foregroundStyle(Theme.muted.opacity(0.8)) }
            }
            Spacer()
            Text(value).font(Theme.rounded(16))
        }
        .padding(.vertical, 15)
        .overlay(alignment: .bottom) {
            if !last { Rectangle().fill(Theme.divider).frame(height: 1) }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Asks for the profile on first launch, and edits it afterwards.
struct ProfileForm: View {
    private enum Field {
        case name, age, height, weight, maxHeartRate, restingHeartRate
    }

    private enum Limits {
        static let age = 10...100
        static let heightCm = 80.0...250.0
        static let weightKg = 20.0...300.0
        static let maxHeartRate = 100...230
        static let restingHeartRate = 30...99
    }

    let existing: Profile?
    var onCancel: (() -> Void)?
    let onSave: (Profile) -> Void

    @State private var name: String
    @State private var age: String
    @State private var gender: Profile.Gender
    @State private var height: String
    @State private var weight: String
    @State private var maxHeartRate: String
    @State private var restingHeartRate: String
    @FocusState private var focus: Field?

    init(existing: Profile?, onCancel: (() -> Void)? = nil, onSave: @escaping (Profile) -> Void) {
        self.existing = existing
        self.onCancel = onCancel
        self.onSave = onSave
        _name = State(initialValue: existing?.name ?? "")
        _age = State(initialValue: existing.map { "\($0.age)" } ?? "")
        _gender = State(initialValue: existing?.gender ?? .female)
        _height = State(initialValue: existing.map { Format.number($0.heightCm) } ?? "")
        _weight = State(initialValue: existing.map { Format.number($0.weightKg) } ?? "")
        _maxHeartRate = State(initialValue: existing?.measuredMaxHeartRate.map { "\($0)" } ?? "")
        _restingHeartRate = State(initialValue: existing?.knownRestingHeartRate.map { "\($0)" } ?? "")
    }

    var body: some View {
        ZStack {
            AuroraBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(existing == nil ? "About you" : "Edit profile").font(.system(size: 30, weight: .bold))
                        Text("Your max and resting heart rate set your zones. Everything here stays on this phone.")
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.secondary)
                    }
                    Card {
                        field("Name") {
                            TextField("Your name", text: $name)
                                .focused($focus, equals: .name)
                                .textContentType(.givenName)
                                .autocorrectionDisabled()
                        }
                        field("Age") { TextField("years", text: $age).keyboardType(.numberPad).focused($focus, equals: .age) }
                        field("Gender") {
                            Picker("Gender", selection: $gender) {
                                ForEach(Profile.Gender.allCases) { Text($0.title).tag($0) }
                            }
                            .pickerStyle(.menu)
                        }
                        field("Height") {
                            TextField("cm", text: $height).keyboardType(.decimalPad).focused($focus, equals: .height)
                        }
                        field("Weight", last: true) {
                            TextField("kg", text: $weight).keyboardType(.decimalPad).focused($focus, equals: .weight)
                        }
                    }
                    Card {
                        field("Max heart rate") {
                            TextField("optional, bpm", text: $maxHeartRate)
                                .keyboardType(.numberPad)
                                .focused($focus, equals: .maxHeartRate)
                        }
                        field("Resting heart rate", last: true) {
                            TextField("optional, bpm", text: $restingHeartRate)
                                .keyboardType(.numberPad)
                                .focused($focus, equals: .restingHeartRate)
                        }
                    }
                    Text("Leave max empty to estimate it from your age (208 − 0.7 × age). Leave resting empty to let Nadi measure it.")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                    Button {
                        if let profile { onSave(profile) }
                    } label: {
                        Text(existing == nil ? "Continue" : "Save")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Theme.paper, in: Capsule())
                    }
                    .opacity(profile == nil ? 0.4 : 1)
                    .disabled(profile == nil)
                    .padding(.top, 6)
                    if let onCancel {
                        Button("Cancel", action: onCancel)
                            .font(.system(size: 15, weight: .medium))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 24)
                // Number pads have no return key, so a tap outside the fields puts the keyboard away.
                .background {
                    Color.clear.contentShape(Rectangle()).onTapGesture { focus = nil }
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack {
                Spacer()
                Button("Done") { focus = nil }
                    .font(.system(size: 16, weight: .semibold))
                    .frame(minWidth: 64, minHeight: 44)
            }
            .padding(.horizontal, 12)
            .background(.ultraThinMaterial)
            .frame(height: focus == nil ? 0 : nil)
            .clipped()
            .accessibilityHidden(focus == nil)
        }
        .foregroundStyle(Theme.paper)
        .tint(Theme.paper)
        .preferredColorScheme(.dark)
    }

    /// The profile the fields describe, or `nil` while any of them is missing or out of range.
    private var profile: Profile? {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard
            !trimmed.isEmpty,
            let age = Int(age), Limits.age.contains(age),
            let height = Self.decimal(height), Limits.heightCm.contains(height),
            let weight = Self.decimal(weight), Limits.weightKg.contains(weight)
        else { return nil }
        var measured: Int?
        if !maxHeartRate.isEmpty {
            guard let value = Int(maxHeartRate), Limits.maxHeartRate.contains(value) else { return nil }
            measured = value
        }
        var knownResting: Int?
        if !restingHeartRate.isEmpty {
            guard let value = Int(restingHeartRate), Limits.restingHeartRate.contains(value) else { return nil }
            knownResting = value
        }
        return Profile(
            name: trimmed, age: age, gender: gender, weightKg: weight, heightCm: height,
            measuredMaxHeartRate: measured, knownRestingHeartRate: knownResting)
    }

    private static func decimal(_ text: String) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: "."))
    }

    private func field(_ label: String, last: Bool = false, @ViewBuilder input: () -> some View) -> some View {
        HStack {
            Text(label).font(.system(size: 15)).foregroundStyle(Theme.secondary)
            Spacer()
            input()
                .font(Theme.rounded(16))
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 190, alignment: .trailing)
        }
        .frame(minHeight: 52)
        .overlay(alignment: .bottom) {
            if !last { Rectangle().fill(Theme.divider).frame(height: 1) }
        }
    }
}
