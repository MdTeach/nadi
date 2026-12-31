import SwiftUI

/// One finished activity: its heart-rate chart and the time spent in each zone.
struct ActivityDetailView: View {
    private static let zoneRanges = ["<50%", "50–60%", "60–70%", "70–80%", "80–90%", "90–100%"]
    private static let notableSecs: TimeInterval = 10

    @EnvironmentObject private var activities: ActivityStore
    @Environment(\.dismiss) private var dismiss
    let id: UUID
    let range: HeartRateRange

    @State private var confirmingDelete = false

    var body: some View {
        ZStack {
            AuroraBackground()
            if let activity = activities.activity(id: id) {
                content(activity)
            }
        }
        .foregroundStyle(Theme.paper)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func content(_ activity: Activity) -> some View {
        let summary = range.summary(of: activity.samples)
        let total = summary.zoneSecs.reduce(0, +)
        return ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 12) {
                    header(activity)
                    if let note = timeNote(activity, inZones: total) {
                        Text(note).font(.system(size: 13)).foregroundStyle(Theme.secondary)
                    }
                }
                HeartChart(samples: activity.samples, showsAxes: true).frame(height: 190)
                StatRow(items: [
                    ("Average", summary.averageBpm.map(Int.init)),
                    ("Peak", summary.peakBpm.map(Int.init)),
                    ("Lowest", summary.lowestBpm.map(Int.init)),
                ])
                VStack(spacing: 10) {
                    ForEach((0..<summary.zoneSecs.count).reversed(), id: \.self) { zone in
                        zoneRow(zone, secs: summary.zoneSecs[zone], total: total)
                    }
                    Text(basis).font(.system(size: 12)).foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button("Delete activity", role: .destructive) { confirmingDelete = true }
                    .font(.system(size: 14, weight: .medium))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .confirmationDialog("Delete this activity?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                dismiss()
                activities.delete(activity)
            }
        } message: {
            Text("This cannot be undone.")
        }
    }

    private func header(_ activity: Activity) -> some View {
        let clock = Format.clock(activity.duration)
        return HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 40, height: 40)
                    .background(Theme.paper.opacity(0.08), in: Circle())
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Back")
            VStack(alignment: .leading, spacing: 3) {
                Text(activity.kind.title.uppercased()).font(.system(size: 16, weight: .bold)).kerning(2)
                Text(when(activity)).font(Theme.rounded(13, .regular)).foregroundStyle(Theme.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                CapsLabel("Duration")
                Text("\(clock.hoursMinutes):\(clock.seconds)").font(Theme.rounded(20, .semibold))
            }
        }
    }

    private var basis: String {
        guard let resting = range.resting else {
            return "Zones are shares of your max heart rate, \(range.max) bpm. They get more accurate once Nadi knows your resting heart rate."
        }
        return "Zones are shares of your heart rate reserve, from \(resting) bpm at rest to \(range.max) bpm max."
    }

    /// Explains why the duration is shorter than start to end, or the zones shorter than the duration.
    private func timeNote(_ activity: Activity, inZones: Double) -> String? {
        let missing = activity.duration - inZones
        var parts: [String] = []
        if activity.paused >= Self.notableSecs { parts.append("Paused for \(Format.span(activity.paused)).") }
        if missing >= Self.notableSecs {
            parts.append("No heart rate for \(Format.span(missing)), so the zones add up to less than the duration.")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    private func zoneRow(_ zone: Int, secs: Double, total: Double) -> some View {
        let share = total > 0 ? secs / total : 0
        let clock = Format.clock(secs)
        return VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(zone == 0 ? "REST" : "ZONE \(zone)")
                    .font(.system(size: 12, weight: .bold))
                    .kerning(1.4)
                Text("(\(Self.zoneRanges[zone]))")
                    .font(Theme.rounded(12))
                    .foregroundStyle(Theme.secondary)
                Text("\(Int((share * 100).rounded()))%")
                    .font(Theme.rounded(12, .semibold))
                    .foregroundStyle(Theme.zone(zone))
                Spacer()
                (Text(clock.hoursMinutes).font(Theme.rounded(18, .semibold))
                    + Text(":\(clock.seconds)").font(Theme.rounded(13)).foregroundColor(Theme.secondary))
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    HatchedTrack()
                    Capsule().fill(Theme.zone(zone))
                        .frame(width: share > 0 ? max(8, geometry.size.width * share) : 0)
                }
            }
            .frame(height: 8)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private func when(_ activity: Activity) -> String {
        let calendar = Calendar.current
        let day =
            if calendar.isDateInToday(activity.start) {
                "Today"
            } else if calendar.isDateInYesterday(activity.start) {
                "Yesterday"
            } else {
                activity.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            }
        let time = Date.FormatStyle.dateTime.hour().minute()
        return "\(day), \(activity.start.formatted(time)) to \(activity.end.formatted(time))"
    }
}

/// The empty part of a zone bar, drawn as faint diagonal strokes.
private struct HatchedTrack: View {
    private static let spacing: CGFloat = 6

    var body: some View {
        Canvas { context, size in
            var path = Path()
            var x = -size.height
            while x < size.width {
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
                x += Self.spacing
            }
            context.stroke(path, with: .color(Theme.paper.opacity(0.16)), lineWidth: 1)
        }
        .clipShape(Capsule())
    }
}
