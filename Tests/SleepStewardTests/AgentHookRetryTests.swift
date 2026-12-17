@testable import SleepStewardAppCore
@testable import SleepStewardShared
import Foundation
import Testing

/// An agent's settings file the app cannot change is not tried again every 20 s (each try raised
/// the error alert again): only when the file changes, or when the person asks.
@Suite struct AgentHookRetryTests {
    private let claude = AgentHookTarget.all.first { $0.agent == .claude }!
    private let executable = "/Applications/SleepSteward.app/Contents/MacOS/SleepSteward"
    private let fm = FileManager.default

    @Test func anEmptyFileIsTakenForAnEmptyObject() throws {
        let home = try temporaryFolder()
        defer { try? fm.removeItem(at: home) }
        let file = home.appendingPathComponent("settings.json")
        try Data().write(to: file)
        try AgentHookFile.install(claude, at: file, executable: executable)
        #expect(AgentHookFile.read(file)?["hooks"] != nil)
    }

    @Test func aFileThatFailedIsNotTriedAgainUntilItChanges() throws {
        let home = try temporaryFolder()
        defer { try? fm.removeItem(at: home) }
        let file = home.appendingPathComponent("settings.json")
        try Data("{ not json".utf8).write(to: file)
        var retry = AgentHookRetry()
        #expect(retry.shouldTry(file))
        retry.failed(file)
        #expect(!retry.shouldTry(file))

        try Data("{}".utf8).write(to: file)
        #expect(retry.shouldTry(file))
    }

    @Test func aFileThatWorksAgainIsForgotten() throws {
        let home = try temporaryFolder()
        defer { try? fm.removeItem(at: home) }
        let file = home.appendingPathComponent("settings.json")
        try Data("{ not json".utf8).write(to: file)
        var retry = AgentHookRetry()
        retry.failed(file)
        retry.succeeded(file)
        #expect(retry.shouldTry(file))
    }
}
