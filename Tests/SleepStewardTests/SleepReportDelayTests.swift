import Testing
@testable import SleepStewardAppCore

/// "Sleep report" is a picker (owner, 2026-12-20): Never, Immediately, then after 5 minutes to
/// 8 hours asleep, as the hibernation delay. Stored as before: the switch's key, and the minimum
/// sleep in minutes (no key: 4 hours, the former fixed minimum).
@Suite struct SleepReportDelayTests {
    @Test func offersNeverImmediatelyThenDelays() {
        #expect(SleepReportDelay.choices(current: 240) == [-1, 0, 5, 15, 30, 60, 120, 240, 480])
    }

    /// A value set by hand (`defaults write ... sleepReportMinimumMinutes -int 2`) is shown too.
    @Test func keepsAValueSetByHand() {
        #expect(SleepReportDelay.choices(current: 2) == [-1, 0, 2, 5, 15, 30, 60, 120, 240, 480])
    }

    @Test func shownFromTheStoredKeys() {
        #expect(SleepReportDelay.shown(enabled: false, storedMinutes: 30) == -1)
        #expect(SleepReportDelay.shown(enabled: true, storedMinutes: nil) == 240)  // 2.0.x switch on
        #expect(SleepReportDelay.shown(enabled: true, storedMinutes: 0) == 0)
        #expect(SleepReportDelay.shown(enabled: true, storedMinutes: 15) == 15)
        #expect(SleepReportDelay.shown(enabled: true, storedMinutes: -3) == 240)
    }

    @Test func minimumSleepInSeconds() {
        #expect(SleepReportDelay.minimumSleep(storedMinutes: nil) == 4 * 3600)
        #expect(SleepReportDelay.minimumSleep(storedMinutes: 0) == 0)
        #expect(SleepReportDelay.minimumSleep(storedMinutes: 30) == 30 * 60)
        #expect(SleepReportDelay.minimumSleep(storedMinutes: -1) == 4 * 3600)
    }
}
