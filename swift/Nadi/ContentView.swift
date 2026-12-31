import SwiftUI

enum Route: Hashable {
    case activity(UUID)
    case strap
}

struct ContentView: View {
    enum Tab {
        case home, profile
    }

    @EnvironmentObject private var profiles: ProfileStore
    @EnvironmentObject private var activities: ActivityStore
    @EnvironmentObject private var recorder: ActivityRecorder
    @EnvironmentObject private var resting: RestingHeartRateStore

    @State private var tab = Tab.home
    @State private var path: [Route] = []
    @State private var choosingActivity = false
    @State private var chosenKind: ActivityKind?

    var body: some View {
        Group {
            if let profile = profiles.profile {
                main(profile)
            } else {
                ProfileForm(existing: nil, onSave: profiles.save)
            }
        }
        .foregroundStyle(Theme.paper)
        .tint(Theme.paper)
        .preferredColorScheme(.dark)
    }

    private func main(_ profile: Profile) -> some View {
        let range = profile.heartRateRange(measuredResting: resting.bpm)
        return NavigationStack(path: $path) {
            ZStack(alignment: .bottom) {
                AuroraBackground()
                Group {
                    switch tab {
                    case .home: HomeView(range: range)
                    case .profile: ProfileView(profile: profile)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                TabBar(tab: $tab) { choosingActivity = true }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .activity(let id): ActivityDetailView(id: id, range: range)
                case .strap: StrapView()
                }
            }
        }
        // Recording starts once the sheet is gone, so the two presentations never overlap.
        .sheet(isPresented: $choosingActivity, onDismiss: startChosenActivity) {
            StartSheet { kind in
                chosenKind = kind
                choosingActivity = false
            }
        }
        .fullScreenCover(isPresented: .constant(recorder.recording != nil)) {
            RunningView(range: range) { activity in
                activities.add(activity)
                tab = .home
                path = [.activity(activity.id)]
            }
        }
    }

    private func startChosenActivity() {
        guard let kind = chosenKind else { return }
        chosenKind = nil
        recorder.start(kind)
    }
}

/// The floating bar: Home, a raised Start button, Profile.
private struct TabBar: View {
    private static let barHeight: CGFloat = 64
    private static let startSize: CGFloat = 64

    @Binding var tab: ContentView.Tab
    let start: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            item(.home, title: "Home", symbol: "house.fill")
            Button(action: start) {
                VStack(spacing: 5) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.ink)
                        .frame(width: Self.startSize, height: Self.startSize)
                        .background(Theme.paper, in: Circle())
                        .shadow(color: Theme.waterOnInk.opacity(0.22), radius: 10, y: 3)
                    Text("Start").font(.system(size: 11, weight: .semibold))
                }
                .offset(y: -17)
            }
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Start activity")
            item(.profile, title: "Profile", symbol: "person")
        }
        .frame(height: Self.barHeight)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Theme.divider, lineWidth: 1))
        .padding(.horizontal, 20)
        .padding(.bottom, 6)
    }

    private func item(_ target: ContentView.Tab, title: String, symbol: String) -> some View {
        let active = tab == target
        return Button {
            tab = target
        } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 18, weight: .medium))
                Text(title).font(.system(size: 11, weight: .semibold))
                Circle().fill(active ? Theme.paper : .clear).frame(width: 4, height: 4)
            }
            .foregroundStyle(active ? Theme.paper : Theme.muted.opacity(0.75))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
