import Foundation
import Testing
@testable import SleepStewardAppCore
@testable import SleepStewardShared

private let otherDisablesSleep: (inout DaemonStatus) -> Void = {
    $0.sleepDisabled = true
    $0.sleepDisabledBySleepSteward = false
}

/// The status line: first line of the menu at rest, also spoken by the menu bar icon.
@Suite struct StatusLineTests {
    @Test(arguments: [
        (ServiceState.checking, "Checking…"),
        (.requiresApproval, "Waiting for approval in System Settings"),
        (.notRegistered, "Background service not installed"),
        (.notFound, "Background service missing: run Sleep Steward from the Applications folder"),
        (.notResponding, "Background service not responding"),
    ])
    func serviceNotRunning(state: ServiceState, line: String) {
        for variant in MacVariant.all {
            let text = text(appStatus(), on: variant, service: state)
            #expect(text.statusLine == line)
            #expect(text.statusLineSymbol == nil)
        }
    }

    @Test func noStatusYet() {
        #expect(text(nil).statusLine == "Checking…")
        #expect(text(nil).statusLineSymbol == nil)
    }

    @Test(arguments: MacVariant.all)
    func anotherAppDisablesSleep(variant: MacVariant) {
        let text = text(appStatus(SleepStewardSettings(), otherDisablesSleep), on: variant)
        #expect(text.statusLine == "Sleep is disabled on this Mac (pmset disablesleep)")
        #expect(text.statusLineSymbol == "exclamationmark.triangle.fill")
        #expect(text.sleepDisabledByOther)
        #expect(!text.canSleepNow)
    }

    @Test func sleepNowNeedsTheService() {
        #expect(text(appStatus()).canSleepNow)
        #expect(!text(appStatus(), service: .notResponding).canSleepNow)
        // `disablesleep` held by Sleep Steward itself is released first.
        #expect(text(appStatus { $0.sleepDisabled = true; $0.sleepDisabledBySleepSteward = true }).canSleepNow)
        #expect(!text(nil).sleepDisabledByOther)
    }

    @Test(arguments: [
        (Rule.Action?.none, "Sleeps when you close the lid", "laptopcomputer"),
        (.sleep, "Sleeps when you close the lid", "laptopcomputer"),
        (.stayAwake, "Rule: stays awake when you close the lid", "list.bullet.rectangle"),
        (.macOS, "macOS decides when you close the lid", "laptopcomputer"),
    ])
    func portable(action: Rule.Action?, line: String, symbol: String) {
        let status = appStatus { $0.lidPlan = action.map { LidPlan(action: $0, hibernateDelayMinutes: 60) } }
        for variant in [MacVariant.fullPortable, .litePortable] {
            #expect(text(status, on: variant).statusLine == line)
            #expect(text(status, on: variant).statusLineSymbol == symbol)
        }
        for variant in [MacVariant.fullDesktop, .liteDesktop] {
            #expect(text(status, on: variant).statusLine == "Sleeps when its screen turns off")
            #expect(text(status, on: variant).statusLineSymbol == "display")
        }
    }

    /// "For now" only when a rule or the other power source would do something else.
    @Test func macOSDecidesForNow() {
        func line(_ settings: SleepStewardSettings, rule: Rule? = nil) -> String {
            text(appStatus(settings) { $0.lidPlan = LidPlan(action: .macOS, hibernateDelayMinutes: 60, rule: rule) }).statusLine
        }
        let lasting = "macOS decides when you close the lid"
        #expect(line(SleepStewardSettings(enabled: false)) == lasting)
        #expect(line(SleepStewardSettings(enabled: false, separateBatterySettings: true,
                                          battery: PowerSourceProfile(enabled: false))) == lasting)
        // Not used without "Different settings on battery".
        #expect(line(SleepStewardSettings(enabled: false, battery: PowerSourceProfile(enabled: true))) == lasting)
        #expect(line(SleepStewardSettings(enabled: false, separateBatterySettings: true,
                                          battery: PowerSourceProfile(enabled: true))) == lasting + ", for now")
        #expect(line(SleepStewardSettings(), rule: Rule(power: .adapter, action: .macOS)) == lasting + ", for now")
    }

    /// macOS's "Prevent automatic sleeping when the display is off" (`sleep 0`).
    @Test func desktopThatNeverSleepsOnItsOwn() {
        for variant in [MacVariant.fullDesktop, .liteDesktop] {
            let text = text(appStatus(), on: variant, neverSleeps: true)
            #expect(text.statusLine == "Does not sleep on its own")
            #expect(text.summary.hasPrefix("Your Mac mini does not sleep on its own: Energy settings prevent it."))
        }
        // The line of a portable is about the lid.
        #expect(text(appStatus(), neverSleeps: true).statusLine == "Sleeps when you close the lid")
    }
}

/// Quitting ends what keeps the Mac awake: asked first only then (owner, 2026-12-24).
@Suite struct QuitTests {
    @Test func asksOnlyWhileSleepStewardKeepsTheMacAwake() {
        #expect(!text(appStatus()).asksBeforeQuitting)
        #expect(!text(nil).asksBeforeQuitting)
        #expect(text(appStatus { $0.session = StayAwakeSession(started: t0, until: nil) }).asksBeforeQuitting)
        #expect(text(appStatus { $0.agents = [agent(.claude)]; $0.keepingAwake = true }).asksBeforeQuitting)
        #expect(text(appStatus(SleepStewardSettings(watchedApps: [videoApp])) {
            $0.apps = [activity(videoApp, .working)]
            $0.keepingAwake = true
        }).asksBeforeQuitting)
        // Other apps keep the Mac awake with or without Sleep Steward.
        #expect(!text(appStatus(), blockers: [blocker("Safari")]).asksBeforeQuitting)
        // Work that holds nothing.
        #expect(!text(appStatus { $0.agents = [agent(.claude)] }).asksBeforeQuitting)
    }
}

@Suite struct IconStateTests {
    private let session = StayAwakeSession(started: t0, until: nil)

    @Test func inactiveForProblemsOnly() {
        #expect(text(appStatus(), service: .notResponding).iconState == .inactive)
        #expect(text(nil).iconState == .inactive)
        #expect(text(appStatus(SleepStewardSettings(), otherDisablesSleep)).iconState == .inactive)
        #expect(text(appStatus()).iconState == .active)
        #expect(text(appStatus(SleepStewardSettings(enabled: false))).iconState == .active)
    }

    /// `disablesleep`, a closed lid kept awake, or an idle-sleep assertion outside a session.
    @Test(arguments: [
        { $0.sleepDisabled = true; $0.sleepDisabledBySleepSteward = true },
        { $0.keepingAwake = true },
        { $0.idleSleepPrevented = true },
    ] as [@Sendable (inout DaemonStatus) -> Void])
    func workHoldsTheMac(hold: @Sendable (inout DaemonStatus) -> Void) {
        let agents = appStatus { $0.agents = [agent(.claude)]; hold(&$0) }
        #expect(text(agents).iconState == .awake(.agents))
        let apps = appStatus(SleepStewardSettings(watchedApps: [videoApp])) {
            $0.apps = [activity(videoApp, .finishing)]
            hold(&$0)
        }
        #expect(text(apps).iconState == .awake(.app))
        let aiApps = appStatus(SleepStewardSettings(watchedApps: [aiApp])) {
            $0.apps = [activity(aiApp, .working)]
            hold(&$0)
        }
        #expect(text(aiApps).iconState == .awake(.agents))
        // Nothing at work, or work that holds nothing.
        #expect(text(appStatus(SleepStewardSettings(), hold)).iconState == .active)
    }

    @Test func workThatHoldsNothing() {
        let status = appStatus(SleepStewardSettings(watchedApps: [videoApp])) {
            $0.agents = [agent(.claude)]
            $0.apps = [activity(videoApp, .working)]
        }
        #expect(text(status).iconState == .active)
        let idle = appStatus(SleepStewardSettings(watchedApps: [videoApp])) {
            $0.apps = [activity(videoApp, .idle)]
            $0.keepingAwake = true
        }
        #expect(text(idle).iconState == .active)
    }

    @Test func agentsSwitchedOff() {
        let status = appStatus(SleepStewardSettings(keepAwakeForAgents: false)) {
            $0.agents = [agent(.claude)]
            $0.keepingAwake = true
        }
        #expect(text(status).iconState == .active)
    }

    @Test func precedence() {
        var status = appStatus(SleepStewardSettings(watchedApps: [videoApp])) {
            $0.session = session
            $0.agents = [agent(.claude)]
            $0.apps = [activity(videoApp, .working)]
            $0.keepingAwake = true
        }
        let blockers = [blocker("Safari")]
        #expect(text(status, blockers: blockers).iconState == .awake(.session))
        status.session = nil
        #expect(text(status, blockers: blockers).iconState == .awake(.agents))
        status.agents = []
        #expect(text(status, blockers: blockers).iconState == .awake(.app))
        status.apps = []
        #expect(text(status, blockers: blockers).iconState == .awake(.others))
    }

    @Test func badges() {
        #expect(AwakeReason.allCases.map(\.badgeSymbol)
            == ["cup.and.saucer.fill", "sparkles", "hourglass", "hand.raised.fill"])
    }

    @Test func awakeStartIsTheOldestKnownDate() {
        let later = t0 + 600
        #expect(text(appStatus(), minutes: 5).awakeStart == t0 + 300)
        #expect(text(appStatus { $0.session = session }, minutes: 5).awakeStart == t0)
        #expect(text(appStatus { $0.keepingAwake = true; $0.agents = [agent(.claude, since: later), agent(.codex)] },
                     minutes: 20).awakeStart == t0)
        #expect(text(appStatus(), blockers: [blocker("A", since: later), blocker("B")], minutes: 20).awakeStart == t0)
        // Other apps count only when they are the reason shown.
        #expect(text(appStatus { $0.session = StayAwakeSession(started: later, until: nil) },
                     blockers: [blocker("B")], minutes: 20).awakeStart == later)
    }
}

@Suite struct SessionTextTests {
    private func session(minutes: Double?) -> DaemonStatus {
        appStatus { $0.session = StayAwakeSession(started: t0, until: minutes.map { t0 + $0 * 60 }) }
    }

    @Test(arguments: [
        (25.0, "25m", "25 min left"), (24.5, "25m", "25 min left"), (60, "1h", "1 h left"),
        (120, "2h", "2 h left"), (80, "1h 20m", "1 h 20 min left"), (-3, "1m", "1 min left"),
    ])
    func timeLeft(minutes: Double, short: String, long: String) {
        let text = text(session(minutes: minutes))
        #expect(text.sessionTimeLeft == short)
        let end = (t0 + minutes * 60).formatted(date: .omitted, time: .shortened)
        #expect(text.sessionLine == "Staying awake until \(end) (\(long))")
    }

    @Test func withoutAnEnd() {
        #expect(text(session(minutes: nil)).sessionTimeLeft == nil)
        #expect(text(session(minutes: nil)).sessionLine == "Staying awake until you turn it off")
    }

    @Test func noSessionOrService() {
        #expect(text(appStatus()).sessionLine == nil)
        #expect(text(appStatus()).sessionTimeLeft == nil)
        #expect(text(session(minutes: 25), service: .notResponding).sessionLine == nil)
        #expect(text(session(minutes: 25), service: .notResponding).sessionTimeLeft == nil)
    }
}
