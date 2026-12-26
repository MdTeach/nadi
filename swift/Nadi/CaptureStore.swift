import Foundation
import NadiSDK

/// Appends every received characteristic value to a file in Documents/captures, one per connection.
final class CaptureStore {
    private static let directoryName = "captures"

    private(set) var fileURL: URL?
    private(set) var packetCount = 0
    private var handle: FileHandle?

    func begin(at date: Date = Date()) {
        end()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd-HHmmss"

        let manager = FileManager.default
        guard let documents = manager.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let directory = documents.appendingPathComponent(Self.directoryName, isDirectory: true)
        let url = directory.appendingPathComponent("nadi-\(formatter.string(from: date))Z.log")
        do {
            try manager.createDirectory(at: directory, withIntermediateDirectories: true)
            guard manager.createFile(atPath: url.path, contents: nil) else { return }
            handle = try FileHandle(forWritingTo: url)
            fileURL = url
        } catch {
            handle = nil
            fileURL = nil
        }
    }

    func record(characteristic: String, data: Data, at date: Date) {
        guard let handle else { return }
        let line = formatCaptureLine(
            atSecs: date.timeIntervalSince1970, characteristic: characteristic, data: data)
        do {
            try handle.write(contentsOf: Data((line + "\n").utf8))
            packetCount += 1
        } catch {
            end()
        }
    }

    func end() {
        try? handle?.close()
        handle = nil
        packetCount = 0
    }
}
