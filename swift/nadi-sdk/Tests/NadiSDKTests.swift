import Foundation
import Testing

@testable import NadiSDK

@Suite struct LiveSessionTests {
  private let hr72With1000MsRR = Data([0x10, 72, 0x00, 0x04])

  @Test func reportsHeartRateAcrossTheBridge() {
    let snapshot = LiveSession().ingest(data: hr72With1000MsRR, atSecs: 0)
    #expect(snapshot?.bpm == 72)
    #expect(snapshot?.hrv == nil)
  }

  @Test func reportsHrvOnceEnoughBeatsArrive() {
    let session = LiveSession()
    let snapshots = (0..<20).map { session.ingest(data: hr72With1000MsRR, atSecs: Double($0)) }
    #expect(snapshots.last??.hrv?.beatsUsed == 20)
  }

  @Test func rejectsInvalidPackets() {
    #expect(LiveSession().ingest(data: Data(), atSecs: 0) == nil)
  }
}

@Suite struct MockStrapTests {
  @Test func simulatedStrapDrivesTheLiveSession() {
    let strap = MockStrap.simulated(scenario: .rest, seed: 1)
    let session = LiveSession()
    var last: LiveSnapshot?
    while let packet = strap.nextPacket(), packet.atSecs <= 120 {
      last = session.ingest(data: packet.data, atSecs: packet.atSecs) ?? last
    }
    #expect((55...70).contains(last?.bpm ?? 0))
    #expect(last?.hrv != nil)
  }

  @Test func replayEndsWithTheCapture() {
    let strap = MockStrap.fromCapture(text: "10.0 2A37 0048\n11.5 2A37 0049\n")
    #expect(strap.nextPacket()?.atSecs == 0)
    #expect(strap.nextPacket()?.atSecs == 1.5)
    #expect(strap.nextPacket() == nil)
  }
}
