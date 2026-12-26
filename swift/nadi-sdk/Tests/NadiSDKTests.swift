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
