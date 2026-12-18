import SleepStewardAppCore
import Testing

/// macOS's "Require password after screen saver begins or display is turned off", read from
/// `sysadminctl -screenLock status` (its standard error; wordings from the binary's strings).
struct ScreenLockDelayTests {
    @Test func parsesDelay() {
        let line = "2026-12-18 15:45:45.149 sysadminctl[14962:2935770] screenLock delay is 5 seconds\n"
        #expect(ScreenLockDelay(sysadminctlOutput: line) == .after(seconds: 5))
        #expect(ScreenLockDelay(sysadminctlOutput: "x screenLock delay is 3600 seconds") == .after(seconds: 3600))
    }

    @Test func parsesImmediateAndOff() {
        #expect(ScreenLockDelay(sysadminctlOutput: "x screenLock delay is 0 seconds") == .immediate)
        #expect(ScreenLockDelay(sysadminctlOutput: "x screenLock delay is immediate") == .immediate)
        #expect(ScreenLockDelay(sysadminctlOutput: "x screenLock is off") == .off)
        #expect(ScreenLockDelay(sysadminctlOutput: "") == .unknown)
        #expect(ScreenLockDelay(sysadminctlOutput: "Error: something") == .unknown)
    }

    /// People who had "Lock the screen when your Mac sleeps" on are warned once when macOS does not
    /// ask for the password within a minute.
    @Test func warnsOnlyWhenNotProtectedSoon() {
        #expect(!ScreenLockDelay.immediate.warnsFormerLockUser)
        #expect(!ScreenLockDelay.after(seconds: 60).warnsFormerLockUser)
        #expect(ScreenLockDelay.after(seconds: 300).warnsFormerLockUser)
        #expect(ScreenLockDelay.off.warnsFormerLockUser)
        #expect(ScreenLockDelay.unknown.warnsFormerLockUser)
    }
}
