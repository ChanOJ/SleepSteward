import Foundation
import Testing
@testable import SleepStewardShared

/// A desktop Mac (no lid): delayed hibernation follows any sleep.
@Suite struct DesktopHibernationTests {
    private func desktop(delayMinutes: Int = 10, enabled: Bool = true)
        -> (PowerController, FakeEffects, MemoryStore) {
        let effects = FakeEffects()
        effects.hasLid = false
        effects.hibernateMode = 0
        let store = MemoryStore()
        let controller = PowerController(
            settings: SleepStewardSettings(enabled: enabled, hibernateDelayMinutes: delayMinutes),
            effects: effects, store: store)
        controller.start()
        return (controller, effects, store)
    }

    @Test func anySleepSchedulesTheHibernationWake() {
        let (c, e, _) = desktop()
        c.systemWillSleep()  // idle sleep or Apple menu: no lid
        #expect(e.scheduled.count == 1)
        #expect(abs(e.scheduled[0].timeIntervalSince(e.clock) - 600) <= 1)
        #expect(c.state.phase == .awaitingHibernation)
    }

    @Test func neverAndImmediatelyScheduleNothing() {
        for minutes in [SleepStewardSettings.never, 0] {
            let (c, e, _) = desktop(delayMinutes: minutes)
            c.systemWillSleep()
            #expect(e.scheduled.isEmpty)
            #expect(c.state.phase == .idle)
        }
    }

    @Test func noWakeWhenEverySleepAlreadyHibernates() {
        let (c, e, _) = desktop()
        e.publishedMode = HibernateMode.hibernate
        c.systemWillSleep()
        #expect(e.scheduled.isEmpty)
    }

    /// On a desktop, mode 25 is hybrid sleep: journaled as a sleep.
    @Test func aHybridSleepIsJournaledAsASleep() {
        let (c, e, _) = desktop()
        var kinds: [SleepEvent.Kind] = []
        c.record = { kind, _ in kinds.append(kind) }
        e.publishedMode = HibernateMode.hibernate
        c.systemWillSleep()
        #expect(kinds == [.sleep])
    }

    /// The journal and the sleep report say "hibernated" for a portable in mode 25.
    @Test func aPortableIn25IsJournaledAsAHibernation() {
        let (c, e, _) = desktop()
        e.hasLid = true
        var kinds: [SleepEvent.Kind] = []
        c.record = { kind, _ in kinds.append(kind) }
        e.publishedMode = HibernateMode.hibernate
        c.systemWillSleep()
        #expect(kinds == [.hibernate, .sleep])
        e.publishedMode = 0
        c.systemDidWake()
        kinds = []
        c.systemWillSleep()
        #expect(kinds == [.sleep])
    }

    @Test func theScheduledWakeHibernatesThenRestoresTheMode() {
        let (c, e, s) = desktop()
        c.systemWillSleep()
        e.advance(600)
        c.systemDidWake()
        #expect(c.state.phase == .hibernating)
        #expect(e.hibernateMode == HibernateMode.hibernate)
        #expect(s.state.savedHibernateMode == 0)
        c.systemWillSleep()
        e.advance(3600)
        c.systemDidWake()  // wake from hibernation
        #expect(e.hibernateMode == 0)
        #expect(c.state == PersistedState())
    }

    @Test func aFullWakeBeforeTheDeadlineIsThePerson() {
        let (c, e, _) = desktop()
        c.systemWillSleep()
        e.advance(120)
        c.systemDidWake()
        #expect(e.scheduled.isEmpty)
        #expect(c.state.phase == .idle)
        #expect(e.hibernateMode == 0)
    }

    @Test func aDarkWakeBeforeTheDeadlineKeepsThePlan() {
        let (c, e, _) = desktop()
        c.systemWillSleep()
        e.advance(120)
        c.systemDidWake(fullWake: false)
        #expect(c.state.phase == .awaitingHibernation)
        #expect(e.scheduled.count == 1)
    }

    @Test func theDeadlineTimerHibernatesDuringADarkWake() {
        let (c, e, _) = desktop()
        c.systemWillSleep()
        c.systemDidWake(fullWake: false)
        e.advance(600)  // the timer armed by the schedule fires
        #expect(c.state.phase == .hibernating)
    }

    // MARK: Hybrid sleep (hibernatemode 25 or 0, original recorded at takeover)

    /// A desktop set up for hybrid sleep: `mode` before the takeover.
    private func adopted(delayMinutes: Int = 10, mode: Int = 0)
        -> (PowerController, FakeEffects, MemoryStore) {
        let (c, e, s) = desktop(delayMinutes: delayMinutes)
        e.hibernateMode = mode
        _ = c.adoptDesktopHibernateMode()
        #expect(c.state.desktopOriginalHibernateMode == mode)
        #expect(s.state.desktopOriginalHibernateMode == mode)
        return (c, e, s)
    }

    @Test func freshInstallTurnsHybridSleepOn() {
        let (c, e, s) = desktop(delayMinutes: SleepStewardSettings().hibernateDelayMinutes)
        #expect(c.settings.hibernateDelayMinutes == 60)
        let settings = c.adoptDesktopHibernateMode()
        #expect(e.hibernateMode == HibernateMode.hibernate)
        #expect(c.state.desktopOriginalHibernateMode == 0)
        #expect(s.state.desktopOriginalHibernateMode == 0)  // saved at once: survives a restart
        #expect(settings?.hibernateDelayMinutes == 0)
        #expect(c.settings.hibernateDelayMinutes == 0)
    }

    @Test func neverKeepsSleepOnly() {
        let (c, e, s) = desktop(delayMinutes: SleepStewardSettings.never)
        e.hibernateMode = 3
        #expect(c.adoptDesktopHibernateMode() == nil)
        #expect(e.hibernateMode == 0)
        #expect(c.state.desktopOriginalHibernateMode == 3)
        #expect(s.state.desktopOriginalHibernateMode == 3)
        #expect(c.settings.hibernateDelayMinutes == SleepStewardSettings.never)
    }

    @Test func neverAt25TurnsHybridSleepOn() {
        let (c, e, _) = desktop(delayMinutes: SleepStewardSettings.never)
        e.hibernateMode = HibernateMode.hibernate
        let settings = c.adoptDesktopHibernateMode()
        #expect(e.hibernateMode == HibernateMode.hibernate)
        #expect(settings?.hibernateDelayMinutes == 0)
        #expect(c.state.desktopOriginalHibernateMode == HibernateMode.hibernate)
    }

    @Test func takeoverRunsOnce() {
        let (c, e, _) = adopted(mode: 3)
        e.hibernateMode = 1  // changed by hand
        #expect(c.adoptDesktopHibernateMode() == nil)
        #expect(e.hibernateMode == 1)
        #expect(c.state.desktopOriginalHibernateMode == 3)
    }

    @Test func takeoverRunsOnceAcrossARestart() {
        let (_, e, s) = adopted(mode: 3)
        e.hibernateMode = 1
        let restarted = PowerController(settings: SleepStewardSettings(hibernateDelayMinutes: 0),
                                        effects: e, store: s)
        restarted.start()
        #expect(restarted.adoptDesktopHibernateMode() == nil)
        #expect(e.hibernateMode == 1)
        #expect(restarted.state.desktopOriginalHibernateMode == 3)
    }

    @Test func takeoverWithUnreadableModeChangesNothing() {
        let (c, e, s) = desktop()
        e.hibernateMode = 3
        e.hibernateModeReadFails = true
        #expect(c.adoptDesktopHibernateMode() == nil)
        #expect(c.state.desktopOriginalHibernateMode == nil)
        #expect(s.state.desktopOriginalHibernateMode == nil)
        #expect(e.hibernateMode == 3)
        #expect(c.settings.hibernateDelayMinutes == 10)
        e.hibernateModeReadFails = false  // the next start
        #expect(c.adoptDesktopHibernateMode()?.hibernateDelayMinutes == 0)
        #expect(c.state.desktopOriginalHibernateMode == 3)
        #expect(e.hibernateMode == HibernateMode.hibernate)
    }

    @Test func takeoverWithUnsettableModeChangesNothing() {
        let (c, e, s) = desktop()
        e.hibernateMode = 3
        e.setModeFails = true
        #expect(c.adoptDesktopHibernateMode() == nil)
        #expect(c.state.desktopOriginalHibernateMode == nil)
        #expect(s.state.desktopOriginalHibernateMode == nil)
        #expect(e.hibernateMode == 3)
        #expect(c.settings.hibernateDelayMinutes == 10)
    }

    @Test func portableNeverAdopts() {
        let (c, e, _) = desktop()
        e.hasLid = true
        e.hibernateMode = 3
        #expect(c.adoptDesktopHibernateMode() == nil)
        #expect(c.state.desktopOriginalHibernateMode == nil)
        #expect(e.hibernateMode == 3)
    }

    @Test func switchingHybridSleepSetsTheMode() {
        let (c, e, _) = adopted()
        #expect(e.hibernateMode == HibernateMode.hibernate)
        c.apply(settings: SleepStewardSettings(hibernateDelayMinutes: SleepStewardSettings.never))
        #expect(e.hibernateMode == 0)
        #expect(c.settings.hibernateDelayMinutes == SleepStewardSettings.never)
        c.apply(settings: SleepStewardSettings(hibernateDelayMinutes: 0))
        #expect(e.hibernateMode == HibernateMode.hibernate)
        c.apply(settings: SleepStewardSettings(hibernateDelayMinutes: SleepStewardSettings.never))
        c.apply(settings: SleepStewardSettings(hibernateDelayMinutes: 60))
        #expect(c.settings.hibernateDelayMinutes == 0)
        #expect(e.hibernateMode == HibernateMode.hibernate)

        // Nothing set on a portable...
        let (portable, pe, _) = desktop()
        pe.hasLid = true
        pe.hibernateMode = 3
        portable.apply(settings: SleepStewardSettings(hibernateDelayMinutes: SleepStewardSettings.never))
        portable.apply(settings: SleepStewardSettings(hibernateDelayMinutes: 0))
        #expect(pe.hibernateMode == 3)
        #expect(portable.settings.hibernateDelayMinutes == 0)
        portable.apply(settings: SleepStewardSettings(hibernateDelayMinutes: 60))
        #expect(portable.settings.hibernateDelayMinutes == 60)

        // ... nor before the takeover.
        let (before, be, _) = desktop()
        be.hibernateMode = 3
        before.apply(settings: SleepStewardSettings(hibernateDelayMinutes: SleepStewardSettings.never))
        before.apply(settings: SleepStewardSettings(hibernateDelayMinutes: 0))
        before.apply(settings: SleepStewardSettings(hibernateDelayMinutes: 60))
        #expect(be.hibernateMode == 3)
        #expect(before.settings.hibernateDelayMinutes == 60)
    }

    @Test func unrelatedSettingsChangeKeepsAForeignMode() {
        let (c, e, _) = adopted(delayMinutes: 0)
        #expect(e.hibernateMode == HibernateMode.hibernate)
        e.hibernateMode = 0  // another tool
        var changed = c.settings
        changed.keepAwakeForAgents.toggle()
        c.apply(settings: changed)
        #expect(e.hibernateMode == 0)
    }

    @Test func takeoverWaitsForAPendingHibernationRestore() {
        let effects = FakeEffects()
        effects.hasLid = false
        effects.hibernateMode = HibernateMode.hibernate  // Sleep Steward's own, not restored
        effects.setModeFails = true
        let store = MemoryStore()
        store.state.savedHibernateMode = 3
        let c = PowerController(settings: SleepStewardSettings(hibernateDelayMinutes: 10),
                                effects: effects, store: store)
        c.start()
        effects.setModeFails = false
        #expect(c.adoptDesktopHibernateMode() == nil)
        #expect(c.state.desktopOriginalHibernateMode == nil)
        #expect(store.state.desktopOriginalHibernateMode == nil)
        #expect(effects.hibernateMode == HibernateMode.hibernate)
        #expect(c.settings.hibernateDelayMinutes == 10)
    }

    @Test func masterSwitchKeepsTheMode() {
        let (c, e, _) = adopted(delayMinutes: 0)
        c.apply(settings: SleepStewardSettings(enabled: false, hibernateDelayMinutes: 0))
        #expect(e.hibernateMode == HibernateMode.hibernate)
    }

    @Test func noHibernationWakeOnAnAdoptedDesktop() {
        let (c, e, _) = adopted(delayMinutes: SleepStewardSettings.never)
        #expect(e.hibernateMode == 0)
        e.publishedMode = 0
        c.systemWillSleep()
        #expect(e.scheduled.isEmpty)
        #expect(c.state.phase == .idle)
        // Not even with a delay set before the takeover reached the app.
        let (d, de, _) = adopted(delayMinutes: 10)
        de.hibernateMode = 0
        de.publishedMode = 0
        d.systemWillSleep()
        #expect(de.scheduled.isEmpty)
    }

    @Test func aWakeNeverSetsTheExpectedMode() {
        let (c, e, _) = adopted(delayMinutes: 0)
        e.hibernateMode = 0  // another tool
        e.publishedMode = 0
        c.systemWillSleep()
        e.advance(3600)
        c.systemDidWake()
        #expect(e.hibernateMode == 0)
    }

    @Test func hibernateNowRestoresZero() {
        let (c, e, _) = adopted(delayMinutes: SleepStewardSettings.never)
        #expect(e.hibernateMode == 0)
        c.hibernateNow()
        #expect(e.hibernateMode == HibernateMode.hibernate)
        c.systemWillSleep()
        e.advance(3600)
        c.systemDidWake()
        #expect(e.hibernateMode == 0)
        #expect(c.state.desktopOriginalHibernateMode == 0)
    }

    @Test func restoreDefaultsPutsBackTheOriginal() {
        let (c, e, s) = adopted(mode: 3)
        #expect(e.hibernateMode == HibernateMode.hibernate)
        #expect(c.restoreDefaults())
        #expect(e.hibernateMode == 3)
        #expect(c.state.desktopOriginalHibernateMode == nil)
        #expect(s.state.desktopOriginalHibernateMode == nil)
    }

    @Test func restoreDefaultsKeepsTheOriginalWhenRefused() {
        let (c, e, s) = adopted(mode: 3)
        e.setModeFails = true
        #expect(!c.restoreDefaults())
        #expect(e.hibernateMode == HibernateMode.hibernate)
        #expect(c.state.desktopOriginalHibernateMode == 3)
        #expect(s.state.desktopOriginalHibernateMode == 3)
    }

    /// The app must not remove the daemon while the original is still to put back.
    @Test func aStatusAfterARefusedOriginalIsIncomplete() {
        let (c, e, _) = adopted(mode: 3)
        e.setModeFails = true
        #expect(!c.restoreDefaults())
        let status = DaemonStatus(version: "1", settings: c.settings, phase: c.state.phase, pendingWake: nil,
                                  lidClosed: false, sleepDisabled: false, hibernateMode: e.hibernateMode,
                                  sleepDisabledBySleepSteward: c.state.sleepDisabledBySleepSteward == true,
                                  hibernateModeToRestore: c.state.savedHibernateMode,
                                  desktopOriginalHibernateMode: c.state.desktopOriginalHibernateMode)
        #expect(status.restoreIncomplete)
    }

    /// The original supersedes a hibernation's saved mode: once it is in place, nothing may
    /// later write the saved mode over it.
    @Test func theOriginalSupersedesAStuckSavedMode() {
        let (c, e, s) = adopted(delayMinutes: SleepStewardSettings.never, mode: 3)
        #expect(e.hibernateMode == 0)
        c.hibernateNow()
        #expect(c.state.savedHibernateMode == 0)
        e.hibernateMode = 3  // already the original; putting back 0 is refused
        e.setModeFails = true
        #expect(c.restoreDefaults())
        #expect(c.state.savedHibernateMode == nil)
        #expect(s.state.savedHibernateMode == nil)
        e.setModeFails = false
        c.start()
        #expect(c.restoreDefaults())
        #expect(e.hibernateMode == 3)
    }

    /// The log says which switch failed: the person changed hybrid sleep, not a mode number.
    @Test func aFailedSwitchLogsHybridSleep() {
        let effects = FakeEffects()
        effects.hasLid = false
        effects.hibernateMode = 0
        let store = MemoryStore()
        var lines: [String] = []
        let c = PowerController(settings: SleepStewardSettings(hibernateDelayMinutes: 10),
                                effects: effects, store: store, log: { lines.append($0) })
        c.start()
        _ = c.adoptDesktopHibernateMode()
        effects.setModeFails = true
        c.apply(settings: SleepStewardSettings(hibernateDelayMinutes: SleepStewardSettings.never))
        #expect(lines.contains("hybrid sleep off: could not set hibernatemode 0"))
        effects.hibernateMode = 0  // set by hand: the next switch has something to change
        c.apply(settings: SleepStewardSettings(hibernateDelayMinutes: 0))
        #expect(lines.contains("hybrid sleep on: could not set hibernatemode 25"))
    }

    /// The recorded original is kept on purpose: not a leftover to clean up.
    @Test func anAdoptedStartLogsNoCleanup() {
        let effects = FakeEffects()
        effects.hasLid = false
        effects.hibernateMode = HibernateMode.hibernate
        let store = MemoryStore()
        store.state.desktopOriginalHibernateMode = 3
        var lines: [String] = []
        let c = PowerController(settings: SleepStewardSettings(hibernateDelayMinutes: 0),
                                effects: effects, store: store, log: { lines.append($0) })
        c.start()
        #expect(!lines.contains { $0.contains("cleaning up previous state") })
        store.state.savedHibernateMode = 0
        let d = PowerController(settings: SleepStewardSettings(hibernateDelayMinutes: 0),
                                effects: effects, store: store, log: { lines.append($0) })
        d.start()
        #expect(lines.contains { $0.contains("cleaning up previous state") })
    }

    // MARK: Safety guards (their tab is hidden on a desktop Mac)

    /// The heat guard stays on (its default; no switch on a desktop Mac). Screen on, work keeps
    /// the Mac from idle sleep whatever the heat; the guard only gives up `disablesleep`, so that
    /// a very hot Mac working in a dark wake goes back to sleep (`docs/architecture.md`).
    @Test func heatGuardOnlyLetsGoOfDisablesleepWithoutALid() {
        let (c, e, _) = desktop()
        c.agentsChanged(working: true)
        #expect(e.sleepDisabled)
        e.context.thermalPressure = true
        c.reevaluate(trigger: "agent check")
        #expect(!e.sleepDisabled)
        #expect(e.idleSleepReason == .agents)
        #expect(e.sleepRequests == 0)
        #expect(c.notices.isEmpty)
    }

    /// The longest time to stay awake never applies: a session runs until its end.
    @Test func longestTimeDoesNotEndASessionWithoutALid() {
        let effects = FakeEffects()
        effects.hasLid = false
        let c = PowerController(settings: SleepStewardSettings(maxAwakeHours: 1), effects: effects, store: MemoryStore())
        c.start()
        c.startSession(until: nil)
        effects.advance(2 * 3600)
        #expect(c.session != nil)
        #expect(effects.sleepRequests == 0)
        #expect(c.notices.isEmpty)
    }
}
