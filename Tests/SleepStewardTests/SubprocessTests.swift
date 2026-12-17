@testable import SleepStewardShared
import Foundation
import Testing

/// `pmset` runs on the daemon's main queue: a hung one must not freeze the XPC, the signals and
/// the timers that release `disablesleep`.
@Suite struct SubprocessTests {
    @Test func returnsTheStatusAndTheOutput() {
        let (status, output) = Subprocess.run("/bin/echo", ["hello"], timeout: 5)
        #expect(status == 0)
        #expect(output == "hello\n")
    }

    @Test func killsAProcessThatRunsPastTheTimeout() {
        let start = Date()
        let (status, _) = Subprocess.run("/bin/sleep", ["30"], timeout: 0.3)
        #expect(status != 0)
        #expect(Date().timeIntervalSince(start) < 5)
    }

    @Test func reportsAProgramThatCannotStart() {
        #expect(Subprocess.run("/nonexistent/program", [], timeout: 1).status == -1)
    }

    @Test func aRefusedChangeIsNotReadBackAgain() {
        var reads = 0
        let applied = Subprocess.confirmed(status: 1, attempts: 5, pause: {}) { reads += 1; return true }
        #expect(!applied)
        #expect(reads == 0)
    }

    @Test func anAcceptedChangeIsReadBackUntilItShows() {
        var reads = 0
        let applied = Subprocess.confirmed(status: 0, attempts: 5, pause: {}) { reads += 1; return reads == 3 }
        #expect(applied)
        #expect(reads == 3)
    }

    @Test func anAcceptedChangeThatNeverShowsGivesUpAfterTheAttempts() {
        var reads = 0
        let applied = Subprocess.confirmed(status: 0, attempts: 5, pause: {}) { reads += 1; return false }
        #expect(!applied)
        #expect(reads == 5)
    }
}
