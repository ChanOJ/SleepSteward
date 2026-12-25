@testable import SleepStewardAppCore
@testable import SleepStewardShared
import Testing

private let ollama = WatchedApp(name: "Ollama", bundlePath: "/Applications/Ollama.app", executables: ["ollama"])
private let handBrake = WatchedApp(name: "HandBrake", bundlePath: "/Applications/HandBrake.app", executables: ["HandBrakeCLI"])
private func isAI(_ app: WatchedApp) -> Bool { app.name == "Ollama" }

/// The first-run choices go to the service in one change: two changes built from the same stale
/// settings overwrote each other (the second one put the AI apps back).
@Suite struct FirstRunSettingsTests {
    private func settings(agents: Bool, watching: [WatchedApp]) -> SleepStewardSettings {
        var settings = SleepStewardSettings()
        settings.keepAwakeForAgents = agents
        settings.watchedApps = watching
        return settings
    }

    @Test func turningTheAgentsOffTakesTheAIAppsOutAndKeepsTheOthers() {
        var s = settings(agents: true, watching: [ollama, handBrake])
        FirstRunSettings.apply(keepAwakeForAgents: false, enabled: true, hibernateDelayMinutes: 30,
                               screenRule: false, aiApps: [ollama], isAI: isAI, to: &s)
        #expect(!s.keepAwakeForAgents)
        #expect(s.watchedApps == [handBrake])
        #expect(s.hibernateDelayMinutes == 30)
    }

    @Test func turningTheAgentsOnWatchesTheAIAppsFoundOnThisMacOnce() {
        var s = settings(agents: false, watching: [ollama])
        FirstRunSettings.apply(keepAwakeForAgents: true, enabled: true, hibernateDelayMinutes: 10,
                               screenRule: false, aiApps: [ollama], isAI: isAI, to: &s)
        #expect(s.keepAwakeForAgents)
        #expect(s.watchedApps == [ollama])
    }

    @Test func turningTheAgentsOnAddsTheAIAppsNotWatchedYet() {
        var s = settings(agents: false, watching: [handBrake])
        FirstRunSettings.apply(keepAwakeForAgents: true, enabled: true, hibernateDelayMinutes: 10,
                               screenRule: false, aiApps: [ollama], isAI: isAI, to: &s)
        #expect(s.watchedApps == [handBrake, ollama])
        var empty = settings(agents: false, watching: [])
        FirstRunSettings.setKeepAwakeForAgents(true, aiApps: [ollama], isAI: isAI, in: &empty)
        #expect(empty.keepAwakeForAgents)
        #expect(empty.watchedApps == [ollama])
    }

    @Test func theScreenChoiceAddsItsRuleAndTheAgentsStayOff() {
        var s = settings(agents: true, watching: [ollama])
        FirstRunSettings.apply(keepAwakeForAgents: false, enabled: true, hibernateDelayMinutes: 10,
                               screenRule: true, aiApps: [], isAI: isAI, to: &s)
        #expect(!s.keepAwakeForAgents)
        #expect(s.watchedApps.isEmpty)
        #expect(s.rules.count == 1)
        #expect(s.rules[0].action == .stayAwake)
    }

    @Test func theMacOSChoiceTurnsSleepStewardOff() {
        var s = settings(agents: true, watching: [])
        FirstRunSettings.apply(keepAwakeForAgents: false, enabled: false, hibernateDelayMinutes: 10,
                               screenRule: false, aiApps: [], isAI: isAI, to: &s)
        #expect(!s.enabled)
    }

    @Test func desktopFirstRunKeepsTheDaemonsChoice() {
        var desktop = settings(agents: false, watching: [])
        desktop.hibernateDelayMinutes = 0
        FirstRunSettings.apply(keepAwakeForAgents: false, enabled: true, hibernateDelayMinutes: nil,
                               screenRule: false, aiApps: [], isAI: isAI, to: &desktop)
        #expect(desktop.hibernateDelayMinutes == 0)

        var portable = settings(agents: false, watching: [])
        portable.hibernateDelayMinutes = 0
        FirstRunSettings.apply(keepAwakeForAgents: false, enabled: true, hibernateDelayMinutes: 60,
                               screenRule: false, aiApps: [], isAI: isAI, to: &portable)
        #expect(portable.hibernateDelayMinutes == 60)
    }

    @Test func applyMarksTheSettingsChosen() {
        var s = SleepStewardSettings()
        FirstRunSettings.apply(keepAwakeForAgents: true, enabled: true, hibernateDelayMinutes: nil,
                               screenRule: false, aiApps: [], isAI: isAI, to: &s)
        #expect(s.chosenAtFirstRun == true)
    }

    /// A second account's first run does not overwrite the Mac's settings (owner, 2026-12-18).
    @Test func asksOnlyOnAMacWithoutChosenSettings() {
        #expect(FirstRunSettings.asksSettings(nil))
        #expect(FirstRunSettings.asksSettings(SleepStewardSettings()))
        var chosen = SleepStewardSettings()
        chosen.chosenAtFirstRun = true
        #expect(!FirstRunSettings.asksSettings(chosen))
    }

    /// Settings saved before 2.1 were chosen by an earlier welcome (the daemon wrote its file only
    /// for an app's change); a reset says false and asks again. Final review, 2026-12-18.
    @Test func settingsOfAnEarlierFirstRunAreMarkedAtDaemonStart() {
        var older = SleepStewardSettings()
        let olderChanged = older.markChosenIfSavedBefore(fileExisted: true)
        #expect(olderChanged)
        #expect(older.chosenAtFirstRun == true)
        var fresh = SleepStewardSettings()
        let freshChanged = fresh.markChosenIfSavedBefore(fileExisted: false)
        #expect(!freshChanged)
        #expect(fresh.chosenAtFirstRun == nil)
        var reset = SleepStewardSettings()
        reset.chosenAtFirstRun = false
        let resetChanged = reset.markChosenIfSavedBefore(fileExisted: true)
        #expect(!resetChanged)
        #expect(reset.chosenAtFirstRun == false)
    }

    /// The choices of a second account's welcome never replace the Mac's settings, whatever step
    /// it reached (slow status, approval step). Final review, 2026-12-18.
    @Test func choicesApplyOnlyWhenTheSettingsWereNotChosen() {
        var chosen = SleepStewardSettings()
        chosen.chosenAtFirstRun = true
        #expect(!FirstRunSettings.appliesChoices(to: chosen, afterReset: false))
        #expect(FirstRunSettings.appliesChoices(to: chosen, afterReset: true))
        #expect(FirstRunSettings.appliesChoices(to: SleepStewardSettings(), afterReset: false))
    }
}
