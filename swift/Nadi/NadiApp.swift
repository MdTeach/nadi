import SwiftUI

@main
struct NadiApp: App {
    @StateObject private var ble: BLEManager
    @StateObject private var profiles = ProfileStore()
    @StateObject private var activities = ActivityStore()
    @StateObject private var recorder: ActivityRecorder

    init() {
        let ble = BLEManager()
        let recorder = ActivityRecorder()
        recorder.attach(to: ble)
        _ble = StateObject(wrappedValue: ble)
        _recorder = StateObject(wrappedValue: recorder)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(ble)
                .environmentObject(profiles)
                .environmentObject(activities)
                .environmentObject(recorder)
        }
    }
}
