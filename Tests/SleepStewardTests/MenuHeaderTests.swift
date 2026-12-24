import Foundation
import Testing
@testable import SleepStewardAppCore
@testable import SleepStewardShared

/// The header of the menu: title and grey lines.
@Suite struct MenuHeaderTests {
    private typealias Line = MenuHeader.Line
    private static let never = SleepStewardSettings(hibernateDelayMinutes: SleepStewardSettings.never)
    private let session = StayAwakeSession(started: t0, until: nil)

    private func list(_ names: String...) -> String { names.formatted(.list(type: .and)) }

    // MARK: At rest

    @Test func atRestTheStatusLineThenHibernation() {
        #expect(text(appStatus()).menuHeader == MenuHeader(
            title: "Sleeps when you close the lid",
            lines: [Line(symbol: "battery.75percent", text: "Stops using the battery after 1 hour asleep")]))
        #expect(text(appStatus(Self.never)).menuHeader == MenuHeader(title: "Sleeps when you close the lid", lines: []))
        #expect(text(appStatus(), service: .requiresApproval).menuHeader
            == MenuHeader(title: "Waiting for approval in System Settings", lines: []))
    }

    // MARK: Awake

    @Test(arguments: [
        (0.0, "Sleep prevented for 1 min"), (12.9, "Sleep prevented for 12 min"), (60, "Sleep prevented for 1 h"),
        (120, "Sleep prevented for 2 h"), (65, "Sleep prevented for 1 h 5 min"),
    ])
    func title(minutes: Double, title: String) {
        let status = appStatus { $0.session = session }
        #expect(text(status, minutes: minutes).menuHeader.title == title)
        // The date the app noted wins over the session's.
        #expect(text(status, awakeSince: t0 + 3600, minutes: minutes + 60).menuHeader.title == title)
    }

    @Test func everyLineInOrder() {
        let status = appStatus {
            $0.session = session
            $0.sleepDisabled = true
            $0.sleepDisabledBySleepSteward = true
        }
        #expect(text(status, blockers: [blocker("Safari")]).menuHeader.lines == [
            Line(symbol: "cup.and.saucer.fill", text: "Staying awake until you turn it off"),
            Line(symbol: "hand.raised.fill", text: "Kept awake by Safari"),
            Line(symbol: "apple.logo", text: "> Sleep is greyed out: use Sleep Now"),
            Line(symbol: "battery.75percent", text: "Stops using the battery after 1 hour asleep"),
        ])
    }

    @Test func theLidLineStaysWhileTheLidStillSleeps() {
        #expect(text(appStatus(Self.never), blockers: [blocker("Safari")]).menuHeader.lines == [
            Line(symbol: "hand.raised.fill", text: "Kept awake by Safari"),
            Line(symbol: "laptopcomputer", text: "Sleeps when you close the lid"),
        ])
    }

    @Test func agentsAndApps() {
        func line(_ settings: SleepStewardSettings = Self.never,
                  _ change: (inout DaemonStatus) -> Void) -> Line? {
            text(appStatus(settings) { $0.keepingAwake = true; change(&$0) }).menuHeader.lines.first
        }
        #expect(line { $0.agents = [agent(.claude)] }
            == Line(symbol: "sparkles", text: "Staying awake while Claude Code works"))
        #expect(line { $0.agents = [agent(.claude, finishing: true)] }
            == Line(symbol: "sparkles", text: "Staying awake while Claude Code finishes"))
        // Two sessions of one agent: named once.
        #expect(line { $0.agents = [agent(.claude), agent(.claude, finishing: true)] }
            == Line(symbol: "sparkles", text: "Staying awake while Claude Code works"))
        var ai = Self.never
        ai.watchedApps = [aiApp, videoApp, encoder]
        #expect(line(ai) { $0.agents = [agent(.claude)]; $0.apps = [activity(aiApp, .working), activity(videoApp, .working)] }
            == Line(symbol: "sparkles", text: "Staying awake while \(list("Claude Code", "Ollama")) work"))
        #expect(line(ai) {
            $0.agents = [agent(.claude, finishing: true)]
            $0.apps = [activity(aiApp, .finishing)]
        } == Line(symbol: "sparkles", text: "Staying awake while \(list("Claude Code", "Ollama")) finish"))
        #expect(line(ai) { $0.apps = [activity(videoApp, .working)] }
            == Line(symbol: "hourglass", text: "Staying awake while HandBrake works"))
        #expect(line(ai) { $0.apps = [activity(videoApp, .finishing), activity(encoder, .finishing)] }
            == Line(symbol: "hourglass", text: "Staying awake while \(list("HandBrake", "ffmpeg")) finish"))
    }

    @Test func otherAppsAndServicesByName() {
        #expect(text(appStatus(), blockers: [blocker("Time Machine backup"), blocker("Safari")]).blockersLine
            == "Kept awake by \(list("Time Machine backup", "Safari"))")
        #expect(text(appStatus()).blockersLine == nil)
    }

    @Test func theAppleMenuLineOnlyWhileSleepStewardHoldsDisablesleep() {
        let held = appStatus { $0.sleepDisabled = true; $0.sleepDisabledBySleepSteward = true }
        #expect(text(held).sleepMenuLine == "> Sleep is greyed out: use Sleep Now")
        #expect(text(held, service: .notResponding).sleepMenuLine == nil)
        #expect(text(appStatus()).sleepMenuLine == nil)
    }

    // MARK: The lid line overridden

    @Test func overriddenOnAPortable() {
        let kept = appStatus { $0.keepingAwake = true }
        let disabled = appStatus { $0.sleepDisabled = true; $0.sleepDisabledBySleepSteward = true }
        #expect(text(kept).lidLineOverridden)
        #expect(text(disabled).lidLineOverridden)
        #expect(!text(appStatus()).lidLineOverridden)
        #expect(!text(kept, service: .notResponding).lidLineOverridden)
        // The rule's own line says it.
        var rule = kept
        rule.lidPlan = LidPlan(action: .stayAwake, hibernateDelayMinutes: 60)
        #expect(!text(rule).lidLineOverridden)
        // An idle-sleep assertion alone does not hold a closed lid.
        #expect(!text(appStatus { $0.idleSleepPrevented = true }).lidLineOverridden)
    }

    @Test func liteNeedsTheAdapterAndAScreen() {
        var kept = appStatus { $0.keepingAwake = true }
        #expect(text(kept, on: .litePortable, externalDisplay: true).lidLineOverridden)
        #expect(!text(kept, on: .litePortable, externalDisplay: false).lidLineOverridden)
        kept.onPowerAdapter = false
        #expect(!text(kept, on: .litePortable, externalDisplay: true).lidLineOverridden)
    }

    @Test(arguments: [MacVariant.fullDesktop, .liteDesktop])
    func overriddenOnADesktop(variant: MacVariant) {
        #expect(!text(appStatus(), on: variant).lidLineOverridden)
        #expect(text(appStatus { $0.idleSleepPrevented = true }, on: variant).lidLineOverridden)
        #expect(text(appStatus { $0.sleepDisabledBySleepSteward = true }, on: variant).lidLineOverridden)
        #expect(text(appStatus(), on: variant, blockers: [blocker("Safari")]).lidLineOverridden)
    }

    // MARK: Hibernation

    @Test(arguments: [
        (0, "Stops using the battery right away", "On battery: stops using the battery right away"),
        (60, "Stops using the battery after 1 hour asleep", "On battery: stops using the battery after 1 hour asleep"),
        (120, "Stops using the battery after 2 hours asleep", "On battery: stops using the battery after 2 hours asleep"),
        (15, "Stops using the battery after 15 minutes asleep", "On battery: stops using the battery after 15 minutes asleep"),
        (SleepStewardSettings.never, nil, nil),
    ])
    func hibernationOnAPortable(delay: Int, plain: String?, battery: String?) {
        #expect(text(appStatus(SleepStewardSettings(hibernateDelayMinutes: delay))).menuDetail == plain)
        let separate = appStatus(SleepStewardSettings(separateBatterySettings: true)) {
            $0.onPowerAdapter = false
            $0.lidPlan = LidPlan(action: .sleep, hibernateDelayMinutes: delay)
        }
        #expect(text(separate).menuDetail == battery)
    }

    @Test func noHibernationWhenTheLidDoesNotSleep() {
        #expect(text(appStatus(SleepStewardSettings(enabled: false))).menuDetail == nil)
        #expect(text(appStatus(), service: .notResponding).menuDetail == nil)
        for action in [Rule.Action.stayAwake, .macOS] {
            #expect(text(appStatus { $0.lidPlan = LidPlan(action: action, hibernateDelayMinutes: 60) }).menuDetail == nil)
        }
        // The plan wins over the General lid action.
        #expect(text(appStatus(SleepStewardSettings(enabled: false)) {
            $0.lidPlan = LidPlan(action: .sleep, hibernateDelayMinutes: 0)
        }).menuDetail == "Stops using the battery right away")
    }

    @Test func hybridSleepOnADesktop() {
        func detail(delay: Int = 0, mode: Int? = HibernateMode.hibernate, enabled: Bool = true) -> StatusText {
            text(appStatus(SleepStewardSettings(enabled: enabled, hibernateDelayMinutes: delay)) {
                $0.desktopOriginalHibernateMode = 0
                $0.hibernateMode = mode
            }, on: .fullDesktop)
        }
        #expect(detail().menuDetail == "Hybrid sleep: survives a power cut")
        #expect(detail().menuDetailSymbol == "bolt.shield")
        #expect(detail(mode: 0).menuDetail == nil)
        #expect(detail(delay: SleepStewardSettings.never).menuDetail == nil)
        #expect(detail(enabled: false).menuDetail == nil)
    }

    @Test(arguments: [
        (SleepStewardSettings.never, nil), (0, nil), (60, "Hibernates after 1 hour asleep"),
        (120, "Hibernates after 2 hours asleep"), (15, "Hibernates after 15 minutes asleep"),
    ])
    func desktopWithoutHybridSleep(delay: Int, detail: String?) {
        let text = text(appStatus(SleepStewardSettings(hibernateDelayMinutes: delay)), on: .fullDesktop)
        #expect(text.menuDetail == detail)
        #expect(text.menuDetailSymbol == "snowflake")
    }

    // MARK: macOS services

    @Test func serviceNames() {
        for name in ["Time Machine backup", "Handoff and sharing", "Power management", "Sound", "Contacts sync",
                     "Widgets and app extensions", "Software update", "Safari"] {
            #expect(AwakeList.localizedServiceName(name) == name)
        }
    }
}
