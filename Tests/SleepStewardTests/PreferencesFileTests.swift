import Foundation
import Testing
@testable import SleepStewardAppCore

struct PreferencesFileTests {
    private func write(_ dictionary: [String: Any], to url: URL) throws {
        try PropertyListSerialization.data(fromPropertyList: dictionary, format: .binary, options: 0).write(to: url)
    }

    /// cfprefsd writes the emptied domain seconds after it was cleared (Mac mini and MacBook,
    /// 2026-12-20): the file goes only once that write happened.
    @Test func deletedOnceEmptied() async throws {
        let folder = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("io.example.plist")
        try write(["a": 1], to: file)
        Task.detached {
            try? await Task.sleep(for: .milliseconds(300))
            try? PropertyListSerialization.data(fromPropertyList: [String: Any](), format: .binary, options: 0).write(to: file)
        }
        let flushed = await PreferencesFile.deleteOnceEmptied(path: file.path, timeout: 5, poll: 0.05)
        #expect(flushed)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func deletedAnywayAfterTheTimeout() async throws {
        let folder = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("io.example.plist")
        try write(["a": 1], to: file)
        let flushed = await PreferencesFile.deleteOnceEmptied(path: file.path, timeout: 0.2, poll: 0.05)
        #expect(!flushed)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func noFileNoWait() async {
        let start = Date()
        #expect(await PreferencesFile.deleteOnceEmptied(path: "/nonexistent/io.example.plist", timeout: 5, poll: 0.05))
        #expect(Date().timeIntervalSince(start) < 1)
    }
}
