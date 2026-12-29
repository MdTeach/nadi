import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var activities: ActivityStore
    let maxHeartRate: Int

    @State private var selected = Calendar.current.startOfDay(for: Date())

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var isToday: Bool { selected == today }

    var body: some View {
        let dayActivities = activities.activities(on: selected)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                WeekStrip(selected: $selected, today: today) { !activities.activities(on: $0).isEmpty }
                if dayActivities.isEmpty {
                    emptyState.padding(.top, 70)
                } else {
                    list(dayActivities)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 30, weight: .bold))
                Text(selected, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Spacer(minLength: 8)
            NavigationLink(value: Route.strap) { LiveStatusPill() }
        }
    }

    private var title: String {
        let calendar = Calendar.current
        if isToday { return "Today" }
        if calendar.isDateInYesterday(selected) { return "Yesterday" }
        return selected.formatted(.dateTime.weekday(.wide))
    }

    private func list(_ dayActivities: [Activity]) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                CapsLabel("Activities")
                Spacer()
                Text("\(dayActivities.count) · \(Format.minutes(dayActivities.map(\.duration).reduce(0, +)))")
                    .font(Theme.rounded(12))
                    .foregroundStyle(Theme.secondary)
            }
            ForEach(dayActivities) { activity in
                NavigationLink(value: Route.activity(activity.id)) {
                    ActivityCard(activity: activity, maxHeartRate: maxHeartRate)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "heart")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(Theme.waterOnInk)
                .padding(.bottom, 6)
            Text(isToday ? "No activities today" : "No activities on this day")
                .font(.system(size: 18, weight: .semibold))
            Group {
                if isToday {
                    Text("Tap Start to record an activity.")
                } else {
                    Text("Nothing was recorded on \(selected.formatted(.dateTime.weekday(.wide).day().month(.wide))).")
                }
            }
            .font(.system(size: 14))
            .foregroundStyle(Theme.secondary)
            .multilineTextAlignment(.center)
            if !isToday {
                Button("Back to today") { withAnimation { selected = today } }
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 18)
                    .frame(minHeight: 44)
                    .overlay(Capsule().stroke(Theme.hairline, lineWidth: 1))
                    .padding(.top, 10)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// The status pill, on its own so a new heart rate each second redraws only this.
struct LiveStatusPill: View {
    @EnvironmentObject private var ble: BLEManager

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            StatusPill(status: ble.status, stale: ble.staleReading, laggingBy: laggingBy(at: context.date))
        }
    }

    private func laggingBy(at now: Date) -> String? {
        guard case .lagging(let since) = ble.freshness(at: now) else { return nil }
        return Freshness.age(of: since, at: now)
    }
}

private struct ActivityCard: View {
    let activity: Activity
    let maxHeartRate: Int

    var body: some View {
        let summary = activity.summary(maxHeartRate: maxHeartRate)
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                ActivityIcon(kind: activity.kind)
                VStack(alignment: .leading, spacing: 3) {
                    Text(activity.kind.title).font(.system(size: 16, weight: .semibold))
                    Text("\(activity.start.formatted(.dateTime.hour().minute())) · \(Format.minutes(activity.duration))")
                        .font(Theme.rounded(13, .regular))
                        .foregroundStyle(Theme.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(summary.averageBpm.map { "\($0)" } ?? "--")
                            .font(Theme.rounded(24))
                            .frame(minWidth: 44, alignment: .trailing)
                        Text("bpm").font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.secondary)
                    }
                    Text("Avg HR").font(.system(size: 11, weight: .medium)).foregroundStyle(Theme.secondary)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            ZoneBar(zoneSecs: summary.zoneSecs)
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.cardBorder, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

/// One week, Monday to Sunday, with arrows and a swipe to move between weeks.
private struct WeekStrip: View {
    private static let daySize: CGFloat = 36
    private static let swipeDistance: CGFloat = 40

    @Binding var selected: Date
    let today: Date
    let hasActivity: (Date) -> Bool

    private var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    private var days: [Date] {
        let start = calendar.dateInterval(of: .weekOfYear, for: selected)?.start ?? selected
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private var canGoForward: Bool {
        days.last.map { $0 < today } ?? false
    }

    var body: some View {
        HStack(spacing: 2) {
            arrow("chevron.left", enabled: true) { shift(by: -1) }
            ForEach(days, id: \.self) { day in
                dayCell(day)
            }
            arrow("chevron.right", enabled: canGoForward) { shift(by: 1) }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { drag in
                if drag.translation.width > Self.swipeDistance { shift(by: -1) }
                if drag.translation.width < -Self.swipeDistance, canGoForward { shift(by: 1) }
            }
        )
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = day == selected
        let isToday = day == today
        let isFuture = day > today
        return Button {
            selected = day
        } label: {
            VStack(spacing: 6) {
                Text(day, format: .dateTime.weekday(.narrow))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.secondary)
                Text(day, format: .dateTime.day())
                    .font(Theme.rounded(15, .semibold))
                    .foregroundStyle(isSelected ? Theme.ink : Theme.paper)
                    .frame(width: Self.daySize, height: Self.daySize)
                    .background(isSelected ? Theme.paper : .clear, in: Circle())
                    .overlay(Circle().stroke(isToday && !isSelected ? Theme.waterOnInk : .clear, lineWidth: 1.5))
                Circle()
                    .fill(hasActivity(day) ? Theme.waterOnInk : .clear)
                    .frame(width: 4, height: 4)
            }
            .frame(maxWidth: .infinity)
            .opacity(isFuture ? 0.35 : 1)
        }
        .disabled(isFuture)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func arrow(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .frame(width: 28, height: 28)
                .background(Theme.paper.opacity(0.08), in: Circle())
                .frame(minHeight: 44)
        }
        .opacity(enabled ? 1 : 0.3)
        .disabled(!enabled)
        .accessibilityLabel(symbol == "chevron.left" ? "Previous week" : "Next week")
    }

    private func shift(by weeks: Int) {
        guard let moved = calendar.date(byAdding: .day, value: 7 * weeks, to: selected) else { return }
        withAnimation(.easeInOut(duration: 0.2)) { selected = min(moved, today) }
    }
}
