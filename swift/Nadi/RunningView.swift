import NadiSDK
import SwiftUI

/// The activity in progress: timer, live heart rate and zone, chart, and the controls.
struct RunningView: View {
    private static let ringSize: CGFloat = 208

    @EnvironmentObject private var recorder: ActivityRecorder
    @EnvironmentObject private var ble: BLEManager
    let range: HeartRateRange
    let onFinish: (Activity) -> Void

    @State private var confirmingEnd = false

    var body: some View {
        ZStack {
            AuroraBackground()
            if let recording = recorder.recording {
                content(recording)
            }
        }
        .foregroundStyle(Theme.paper)
        .preferredColorScheme(.dark)
        // Turns the touchscreen off in a pocket, where a stray touch would pause the activity.
        .onAppear { UIDevice.current.isProximityMonitoringEnabled = true }
        .onDisappear { UIDevice.current.isProximityMonitoringEnabled = false }
        .confirmationDialog("End this activity?", isPresented: $confirmingEnd, titleVisibility: .visible) {
            Button("Save activity") {
                if let activity = recorder.finish() { onFinish(activity) }
            }
            Button("Discard", role: .destructive, action: recorder.discard)
            Button("Keep going", role: .cancel) {}
        }
    }

    private func content(_ recording: ActivityRecorder.Recording) -> some View {
        let summary = range.summary(of: recording.samples)
        return VStack(spacing: 0) {
            tag(recording)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(timer(recording.elapsed(at: context.date)))
                    .font(.system(size: 46, weight: .light, design: .rounded).monospacedDigit())
            }
            .padding(.top, 10)
            .opacity(recording.isPaused ? 0.55 : 1)
            Spacer(minLength: 12)
            ring
            Spacer(minLength: 12)
            HeartChart(samples: recording.samples)
                .frame(height: 120)
                .opacity(recording.samples.count > 1 ? 1 : 0)
            StatRow(items: [
                ("Average", summary.averageBpm.map(Int.init)),
                ("Peak", summary.peakBpm.map(Int.init)),
                ("Lowest", summary.lowestBpm.map(Int.init)),
            ])
            .padding(.horizontal, 24)
            .padding(.top, 18)
            controls(recording)
                .padding(.top, 26)
                .padding(.bottom, 12)
        }
        .padding(.top, 18)
    }

    private func tag(_ recording: ActivityRecorder.Recording) -> some View {
        HStack(spacing: 8) {
            Image(systemName: recording.kind.symbol).font(.system(size: 13, weight: .semibold))
            Text(recording.kind.title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .kerning(1.8)
            Circle()
                .fill(recording.isPaused ? Theme.muted : Theme.zone(5))
                .frame(width: 6, height: 6)
            if recording.isPaused {
                Text("PAUSED").font(.system(size: 11, weight: .semibold)).kerning(1.4).foregroundStyle(Theme.secondary)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 30)
        .background(Theme.paper.opacity(0.07), in: Capsule())
    }

    private var ring: some View {
        let zone = ble.bpm.map(range.zone(of:))
        let colour = zone.map(Theme.zone) ?? Theme.muted
        return ZStack {
            Circle().stroke(Theme.paper.opacity(0.08), lineWidth: 5)
            Circle()
                .stroke(colour.opacity(ble.isLive ? 1 : 0.4), lineWidth: 5)
                .shadow(color: colour.opacity(0.45), radius: 12)
                .animation(.easeInOut(duration: 0.4), value: zone)
            VStack(spacing: 2) {
                Text(ble.bpm.map(String.init) ?? "--")
                    .font(.system(size: 68, weight: .light, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
                    .opacity(ble.isLive ? 1 : 0.5)
                Text("bpm").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.secondary)
                Text(zoneTitle(zone))
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1.6)
                    .foregroundStyle(colour)
                    .padding(.top, 6)
            }
        }
        .frame(width: Self.ringSize, height: Self.ringSize)
        .accessibilityElement(children: .combine)
    }

    private func controls(_ recording: ActivityRecorder.Recording) -> some View {
        HStack(alignment: .top, spacing: 44) {
            control("End", symbol: "stop.fill", size: 56, filled: false) { confirmingEnd = true }
            control(
                recording.isPaused ? "Resume" : "Pause",
                symbol: recording.isPaused ? "play.fill" : "pause.fill",
                size: 76, filled: true, action: recorder.togglePause)
            // Balances the End button so Pause sits on the centre line.
            Color.clear.frame(width: 56, height: 56)
        }
    }

    private func control(
        _ title: String, symbol: String, size: CGFloat, filled: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.3, weight: .semibold))
                    .foregroundStyle(filled ? Theme.ink : Theme.paper)
                    .frame(width: size, height: size)
                    .background(filled ? Theme.paper : Theme.paper.opacity(0.06), in: Circle())
                    .overlay(Circle().stroke(filled ? .clear : Theme.hairline, lineWidth: 1))
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.secondary)
            }
            .frame(height: 100, alignment: .center)
        }
        .buttonStyle(.plain)
    }

    private func zoneTitle(_ zone: Int?) -> String {
        guard ble.isLive else { return ble.strapName == nil ? "STRAP NOT CONNECTED" : "RECONNECTING" }
        guard let zone else { return "WAITING FOR HEART RATE" }
        return zone == 0 ? "REST" : "ZONE \(zone)"
    }

    private func timer(_ elapsed: TimeInterval) -> String {
        let total = Int(elapsed)
        return String(format: "%02d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
    }
}
