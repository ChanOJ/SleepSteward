import Foundation
import Testing
@testable import SleepStewardAppCore
@testable import SleepStewardShared

/// The sentence at the top of the General tab.
@Suite struct GeneralSummaryTests {
    private static let lid = "When you close the lid, your Mac goes to sleep, even with a screen plugged in."
    private static let noAgents = SleepStewardSettings(hibernateDelayMinutes: SleepStewardSettings.never)

    private func plan(_ action: Rule.Action, delay: Int = SleepStewardSettings.never, rule: Rule? = nil) -> LidPlan {
        LidPlan(action: action, hibernateDelayMinutes: delay, rule: rule)
    }

    @Test(arguments: MacVariant.all)
    func theStatusLineWhileTheServiceDoesNotRun(variant: MacVariant) {
        #expect(text(appStatus(), on: variant, service: .notResponding).summary
            == "Background service not responding")
        #expect(text(nil, on: variant).summary == "Checking…")
    }

    @Test(arguments: [
        (SleepStewardSettings.never, ""),
        (0, " Right away, it stops using the battery completely (hibernation)."),
        (60, " After 1 hour asleep, it stops using the battery completely (hibernation)."),
        (120, " After 2 hours asleep, it stops using the battery completely (hibernation)."),
        (15, " After 15 minutes asleep, it stops using the battery completely (hibernation)."),
        (90, " After 90 minutes asleep, it stops using the battery completely (hibernation)."),
    ])
    func sleepThenHibernation(delay: Int, sentence: String) {
        // From the settings without a plan, from the plan when there is one.
        #expect(text(appStatus(SleepStewardSettings(hibernateDelayMinutes: delay))).summary == Self.lid + sentence)
        let status = appStatus(SleepStewardSettings(hibernateDelayMinutes: 5)) { $0.lidPlan = plan(.sleep, delay: delay) }
        #expect(text(status).summary == Self.lid + sentence)
    }

    @Test func stayAwakeAndMacOS() {
        #expect(text(appStatus(Self.noAgents) { $0.lidPlan = plan(.stayAwake) }).summary
            == "When you close the lid, your Mac stays awake.")
        #expect(text(appStatus(Self.noAgents) { $0.lidPlan = plan(.macOS, delay: 60) }).summary
            == "When you close the lid, macOS decides.")
    }

    @Test func aRuleComesFirst() {
        let rule = Rule(power: .battery, action: .stayAwake)
        #expect(text(appStatus(Self.noAgents) { $0.lidPlan = plan(.stayAwake, rule: rule) }).summary
            == "A rule applies now. When you close the lid, your Mac stays awake.")
    }

    @Test func onBatteryWithSeparateSettings() {
        var settings = Self.noAgents
        settings.separateBatterySettings = true
        func summary(_ action: Rule.Action, adapter: Bool? = false, rule: Rule? = nil) -> String {
            text(appStatus(settings) { $0.onPowerAdapter = adapter; $0.lidPlan = plan(action, rule: rule) }).summary
        }
        #expect(summary(.sleep)
            == "On battery, when you close the lid, your Mac goes to sleep, even with a screen plugged in.")
        #expect(summary(.macOS) == "On battery, when you close the lid, macOS decides.")
        // On the adapter, with an unknown source, or when a rule applies: the plain sentence.
        #expect(summary(.sleep, adapter: true) == Self.lid)
        #expect(summary(.sleep, adapter: nil) == Self.lid)
        #expect(summary(.sleep, rule: Rule(power: .battery)) == "A rule applies now. " + Self.lid)
    }

    @Test(arguments: [
        (true, true, false, " While AI agents or your chosen apps work, it stays awake."),
        (true, true, true, " While AI agents or your chosen apps work, it stays awake; with the lid closed, only on the power adapter."),
        (true, false, false, " While AI agents work, it stays awake."),
        (true, false, true, " While AI agents work, it stays awake; with the lid closed, only on the power adapter."),
        (false, true, false, " While your chosen apps work, it stays awake."),
        (false, true, true, " While your chosen apps work, it stays awake; with the lid closed, only on the power adapter."),
        (false, false, false, ""),
        (false, false, true, ""),
    ])
    func work(agents: Bool, apps: Bool, adapterOnly: Bool, sentence: String) {
        var settings = Self.noAgents
        settings.keepAwakeForAgents = agents
        settings.watchedApps = apps ? [videoApp] : []
        settings.onlyWhileCharging = adapterOnly
        #expect(text(appStatus(settings), hooks: true).summary == Self.lid + sentence)
        // "Do what macOS does" too; not when the lid keeps the Mac awake anyway.
        #expect(text(appStatus(settings) { $0.lidPlan = plan(.macOS) }, hooks: true).summary
            == "When you close the lid, macOS decides." + sentence)
        #expect(text(appStatus(settings) { $0.lidPlan = plan(.stayAwake) }, hooks: true).summary
            == "When you close the lid, your Mac stays awake.")
    }

    @Test func agentsNeedAHook() {
        #expect(text(appStatus(Self.noAgents), hooks: false).summary == Self.lid)
    }

    @Test func liteSaysWhatItNeedsToStayAwake() {
        let note = " Stay Awake and rules keep it awake with the lid closed only with the power adapter and an external screen plugged in."
        let settings = Self.noAgents.limitedToStoreEdition
        func summary(_ action: Rule.Action) -> String {
            text(appStatus(settings) { $0.lidPlan = plan(action) }, on: .litePortable).summary
        }
        #expect(summary(.sleep) == Self.lid + note)
        #expect(summary(.stayAwake) == "When you close the lid, your Mac stays awake." + note)
        #expect(summary(.macOS) == "When you close the lid, macOS decides.")
    }

    @Test func desktopWithHybridSleep() {
        func summary(delay: Int) -> String {
            text(appStatus(SleepStewardSettings(hibernateDelayMinutes: delay)) { $0.desktopOriginalHibernateMode = 0 },
                 on: .fullDesktop).summary
        }
        #expect(summary(delay: 0) == "Your Mac mini sleeps when its screen turns off. With hybrid sleep, it also saves its memory to disk, so your work survives a power cut.")
        #expect(summary(delay: SleepStewardSettings.never) == "Your Mac mini sleeps when its screen turns off.")
    }

    @Test(arguments: [
        (SleepStewardSettings.never, ""),
        (0, ""),
        (60, " After 1 hour asleep, it saves its memory to disk and turns itself off (hibernation)."),
        (120, " After 2 hours asleep, it saves its memory to disk and turns itself off (hibernation)."),
        (15, " After 15 minutes asleep, it saves its memory to disk and turns itself off (hibernation)."),
    ])
    func desktopWithoutHybridSleep(delay: Int, sentence: String) {
        #expect(text(appStatus(SleepStewardSettings(hibernateDelayMinutes: delay)), on: .fullDesktop).summary
            == "Your Mac mini sleeps when its screen turns off." + sentence)
    }

    /// No lid: neither the plan nor "only on the power adapter" shows.
    @Test func desktopWork() {
        var settings = Self.noAgents
        settings.onlyWhileCharging = true
        let status = appStatus(settings) { $0.lidPlan = plan(.stayAwake, rule: Rule(power: .adapter)) }
        #expect(text(status, on: .fullDesktop, hooks: true).summary
            == "Your Mac mini sleeps when its screen turns off. While AI agents work, it stays awake.")
    }

    @Test func liteDesktop() {
        #expect(text(appStatus(Self.noAgents.limitedToStoreEdition), on: .liteDesktop).summary
            == "Your Mac mini sleeps when its screen turns off.")
    }

    @Test func noSpaceAfterAChineseOrJapaneseFullStop() {
        #expect(StatusText.joinedSentences([]) == "")
        #expect(StatusText.joinedSentences(["One.", "Two."]) == "One. Two.")
        #expect(StatusText.joinedSentences(["一。", "二。"]) == "一。二。")
    }
}
