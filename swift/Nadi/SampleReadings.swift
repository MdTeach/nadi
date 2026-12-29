#if DEBUG
import Foundation
import NadiSDK

/// Fixed readings for viewing the live screen without a strap: launch with `-NadiSampleLive`.
extension LiveReadings {
    static var sample: LiveReadings {
        let now = Date()
        let history = (0..<300).map { second in
            let wave = 6 * sin(Double(second) / 28) + 3 * sin(Double(second) / 9)
            return HRPoint(at: now.addingTimeInterval(Double(second - 299)), bpm: 73 + Int(wave.rounded()))
        }
        return LiveReadings(
            strapName: "WHOOP 4.0",
            bpm: 72,
            history: history,
            hrv: HrvResult(rmssd: 42, sdnn: 51, meanNn: 833, beatsUsed: 31, beatsSeen: 61),
            battery: 85,
            batteryAt: now.addingTimeInterval(-140),
            lastPacket: parseHeartRateMeasurement(data: Data([0x10, 0x48, 0x45, 0x03])),
            lastPacketHex: "10 48 45 03",
            capturedPackets: 91,
            captureURL: nil,
            lastDataAt: now
        )
    }

    static var launchedWithSample: Bool {
        ProcessInfo.processInfo.arguments.contains("-NadiSampleLive")
    }
}
#endif
