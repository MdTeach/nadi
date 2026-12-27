import Foundation
import NadiSDK

/// Delivers a mock strap's packets on the main queue, at the pace a real strap would.
///
/// Launch arguments:
/// - `-NadiMockFeed rest|workout|whoop4` simulates a strap. The simulator defaults to `rest`.
/// - `-NadiMockCapture <path>` replays a capture file instead.
/// - `-NadiMockPrefill <seconds>` delivers that much history at once before going live (default 300).
final class MockFeed {
    struct Configuration {
        let strapName: String
        let makeStrap: () -> MockStrap
        let prefill: TimeInterval
    }

    private static let defaultPrefill: TimeInterval = 300
    private static let seed: UInt64 = 1

    private let configuration: Configuration
    private let deliver: (_ characteristic: String, _ data: Data, _ at: Date) -> Void
    private var strap: MockStrap
    private var startedAt = Date()
    private var generation = 0

    var strapName: String { configuration.strapName }

    init(
        configuration: Configuration,
        deliver: @escaping (_ characteristic: String, _ data: Data, _ at: Date) -> Void
    ) {
        self.configuration = configuration
        self.deliver = deliver
        strap = configuration.makeStrap()
    }

    /// The feed the launch arguments ask for, or `nil` to use Bluetooth.
    static func requestedConfiguration(
        arguments: UserDefaults = .standard
    ) -> Configuration? {
        let prefill = arguments.object(forKey: "NadiMockPrefill") == nil
            ? defaultPrefill
            : arguments.double(forKey: "NadiMockPrefill")

        if let path = arguments.string(forKey: "NadiMockCapture") {
            guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { return nil }
            let name = URL(fileURLWithPath: path).lastPathComponent
            return Configuration(
                strapName: "Replay: \(name)",
                makeStrap: { MockStrap.fromCapture(text: text) },
                prefill: prefill
            )
        }

        var requested = arguments.string(forKey: "NadiMockFeed")
        #if targetEnvironment(simulator)
        requested = requested ?? "rest"
        #endif
        guard let requested else { return nil }

        let scenario: MockScenario
        switch requested {
        case "workout": scenario = .workout
        case "whoop4": scenario = .whoop4Standard
        default: scenario = .rest
        }
        return Configuration(
            strapName: "Mock strap (\(requested))",
            makeStrap: { MockStrap.simulated(scenario: scenario, seed: seed) },
            prefill: prefill
        )
    }

    func start() {
        generation += 1
        strap = configuration.makeStrap()
        // Packets due before now arrive at once, so the screen opens with history on it.
        startedAt = Date().addingTimeInterval(-configuration.prefill)
        pump(generation: generation)
    }

    func stop() {
        generation += 1
    }

    private func pump(generation: Int) {
        guard generation == self.generation else { return }
        while let packet = strap.nextPacket() {
            let due = startedAt.addingTimeInterval(packet.atSecs)
            let wait = due.timeIntervalSinceNow
            if wait > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
                    guard let self, generation == self.generation else { return }
                    self.deliver(packet.characteristic, packet.data, due)
                    self.pump(generation: generation)
                }
                return
            }
            deliver(packet.characteristic, packet.data, due)
        }
    }
}
