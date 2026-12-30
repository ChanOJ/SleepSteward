import Testing
@testable import SleepStewardAppCore
@testable import SleepStewardShared

/// Sleep and wake signals of the Mac App Store edition. macOS sends "has powered on" about 100 ms
/// before "System Capabilities" shows the screen (MacBook, 2026-12-30): read then, a wake by the
/// person looks like a dark wake.
struct WakeSignalsTests {
    @Test func aWakeReadTooEarlyIsCompletedByTheWorkspace() {
        var signals = WakeSignals()
        signals.willSleep()
        #expect(signals.poweredOn(fullWake: false) == false)
        #expect(signals.workspaceDidWake() == true)
    }

    @Test func aFullWakeIsReportedOnce() {
        var signals = WakeSignals()
        signals.willSleep()
        #expect(signals.poweredOn(fullWake: true) == true)
        #expect(signals.workspaceDidWake() == nil)
    }

    @Test func theWorkspaceMayComeFirst() {
        var signals = WakeSignals()
        signals.willSleep()
        #expect(signals.workspaceDidWake() == true)
        #expect(signals.poweredOn(fullWake: true) == nil)
        #expect(signals.poweredOn(fullWake: false) == nil)
    }

    @Test func eachSleepStartsAgain() {
        var signals = WakeSignals()
        for _ in 1...2 {
            signals.willSleep()
            #expect(signals.poweredOn(fullWake: false) == false)
            #expect(signals.workspaceDidWake() == true)
        }
    }

    /// The lid closed after a first sleep, with a Stay Awake session: seen as "closed while going
    /// to sleep" on 2.1.1 (315), which dropped the session's hold.
    @Test func aSessionHoldsTheLidAfterAFirstSleep() {
        let (c, e) = controller(context: PowerContext(onPowerAdapter: true, externalDisplay: true))
        var signals = WakeSignals()
        closeLid(c, e)
        signals.willSleep()
        c.systemWillSleep()
        e.lidClosed = false
        c.lidChanged(closed: false)
        if let full = signals.poweredOn(fullWake: false) { c.systemDidWake(fullWake: full) }
        if let full = signals.workspaceDidWake() { c.systemDidWake(fullWake: full) }
        c.startSession(until: nil)
        closeLid(c, e)
        #expect(c.keepingAwake)
    }
}
