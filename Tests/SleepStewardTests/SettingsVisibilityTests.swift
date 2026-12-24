import Foundation
import Testing
@testable import SleepStewardAppCore
@testable import SleepStewardShared

private func visibility(_ variant: MacVariant, _ status: DaemonStatus? = appStatus(),
                        service: ServiceState = .running, icon: Bool = true) -> SettingsVisibility {
    SettingsVisibility(variant: variant, serviceState: service, status: status, menuBarIconShown: icon)
}

/// A desktop Mac the service took over: hybrid sleep available.
private func adopted(_ settings: SleepStewardSettings = SleepStewardSettings(hibernateDelayMinutes: 0)) -> DaemonStatus {
    appStatus(settings) { $0.desktopOriginalHibernateMode = 0 }
}

@Suite struct SettingsVisibilityTests {
    private typealias Shown = [SettingsTab: Set<Setting>]

    private func shown(_ visibility: SettingsVisibility) -> Shown {
        Setting.allCases.reduce(into: [:]) { shown, setting in
            if let tab = visibility.tab(of: setting) { shown[tab, default: []].insert(setting) }
        }
    }

    private static let menuBar: Set<Setting> = [.menuBarIcon, .menuBarIconStyle, .timeLeft, .badgeAnimation]
    private static let diagnostics: Set<Setting> = [.sleepJournal, .sleepReport]
    private static let lastTabs: [SettingsTab] = [.diagnostics, .app, .about]

    @Test func tabs() {
        for variant in [MacVariant.fullPortable, .litePortable] {
            #expect(visibility(variant).tabs == SettingsTab.allCases)
        }
        for variant in [MacVariant.fullDesktop, .liteDesktop] {
            #expect(visibility(variant).tabs == [.general, .sessions, .diagnostics, .app, .about])
        }
    }

    @Test func fullPortable() {
        #expect(shown(visibility(.fullPortable)) == [
            .general: Self.menuBar.union([.sleepWhenInactive, .lidAction, .hibernateDelay, .separateBattery]),
            .sessions: [.keepScreensOn, .agents, .watchedApps],
            .rules: [.rules, .ruleHibernateDelay],
            .safety: [.heatGuard, .onlyWhileCharging, .longestTime, .batteryFloor, .lowBatteryHibernation,
                      .lowBatteryLevel, .screenLock, .lockOnLidClose],
            .diagnostics: Self.diagnostics,
            .app: [.openAtLogin, .language, .sleepShortcut, .hibernateShortcut],
        ])
    }

    @Test func litePortable() {
        #expect(shown(visibility(.litePortable)) == [
            .general: Self.menuBar.union([.lidAction, .separateBattery]),
            .sessions: [.keepScreensOn],
            .rules: [.rules],
            .safety: [.heatGuard, .longestTime],
            .diagnostics: Self.diagnostics,
            .app: [.openAtLogin, .language, .sleepShortcut],
        ])
    }

    @Test func fullDesktop() {
        let expected: Shown = [
            .general: Self.menuBar.union([.sleepWhenInactive, .hybridSleep, .screenLock]),
            .sessions: [.keepScreensOn, .agents, .watchedApps],
            .diagnostics: Self.diagnostics,
            .app: [.openAtLogin, .language, .sleepShortcut],
        ]
        #expect(shown(visibility(.fullDesktop, adopted())) == expected)
        // Hybrid sleep off: Hibernate Now is there again.
        var off = expected
        off[.app]?.insert(.hibernateShortcut)
        #expect(shown(visibility(.fullDesktop, adopted(SleepStewardSettings(hibernateDelayMinutes: SleepStewardSettings.never)))) == off)
        // Not taken over: the Mac only sleeps, nothing to choose.
        off[.general]?.remove(.hybridSleep)
        #expect(shown(visibility(.fullDesktop)) == off)
        #expect(shown(visibility(.fullDesktop, nil)) == off)
    }

    @Test func liteDesktop() {
        #expect(shown(visibility(.liteDesktop)) == [
            .general: Self.menuBar,
            .sessions: [.keepScreensOn],
            .diagnostics: Self.diagnostics,
            .app: [.openAtLogin, .language, .sleepShortcut],
        ])
    }

    @Test func separateBatterySettingsAddTheirOwn() {
        let status = appStatus(SleepStewardSettings(separateBatterySettings: true))
        func added(_ variant: MacVariant) -> Set<Setting> {
            Set(Setting.allCases.filter { visibility(variant, status).shows($0) && !visibility(variant).shows($0) })
        }
        #expect(added(.fullPortable) == [.batteryLidAction, .batteryHibernateDelay])
        #expect(added(.litePortable) == [.batteryLidAction])
        #expect(added(.fullDesktop) == [])
        #expect(added(.liteDesktop) == [])
    }

    /// What does not need the service.
    private static let withoutService: Set<Setting> = menuBar.union([
        .sleepWhenInactive, .screenLock, .lockOnLidClose, .sleepReport, .openAtLogin, .language, .sleepShortcut,
        .hibernateShortcut,
    ])

    @Test(arguments: MacVariant.all)
    func enabled(variant: MacVariant) {
        let settings = SleepStewardSettings(separateBatterySettings: true, lowBatteryHibernation: true)
        for status in [appStatus(settings), adopted(settings)] {
            let running = visibility(variant, status)
            let stopped = visibility(variant, status, service: .notResponding)
            for setting in Setting.allCases {
                #expect(running.isEnabled(setting) == running.shows(setting), "\(setting)")
                #expect(stopped.isEnabled(setting) == (stopped.shows(setting) && Self.withoutService.contains(setting)),
                        "\(setting)")
            }
        }
    }

    @Test func enabledByAnotherSetting() {
        func enabled(_ setting: Setting, on variant: MacVariant = .fullPortable, _ settings: SleepStewardSettings) -> Bool {
            visibility(variant, appStatus(settings)).isEnabled(setting)
        }
        // "Do what macOS does": no hibernation.
        #expect(!enabled(.hibernateDelay, SleepStewardSettings(enabled: false)))
        #expect(!enabled(.batteryHibernateDelay, SleepStewardSettings(
            separateBatterySettings: true, battery: PowerSourceProfile(enabled: false))))
        #expect(!enabled(.lowBatteryLevel, SleepStewardSettings(lowBatteryHibernation: false)))
        #expect(enabled(.lowBatteryHibernation, SleepStewardSettings(lowBatteryHibernation: false)))
    }

    /// A "Stay awake" rule has no delay of its own: it uses the power source's when it ends.
    @Test func aStayAwakeRuleUsesTheDelayUnderDoWhatMacOSDoes() {
        func enabled(_ rule: Rule, separate: Bool = false) -> [Setting] {
            let settings = SleepStewardSettings(enabled: false, separateBatterySettings: separate,
                                                battery: PowerSourceProfile(enabled: false), rules: [rule])
            return [.hibernateDelay, .batteryHibernateDelay].filter {
                visibility(.fullPortable, appStatus(settings)).isEnabled($0)
            }
        }
        #expect(enabled(Rule(action: .stayAwake)) == [.hibernateDelay])
        #expect(enabled(Rule(power: .battery, action: .stayAwake)) == [.hibernateDelay])
        #expect(enabled(Rule(action: .stayAwake), separate: true) == [.hibernateDelay, .batteryHibernateDelay])
        #expect(enabled(Rule(power: .adapter, action: .stayAwake), separate: true) == [.hibernateDelay])
        #expect(enabled(Rule(power: .battery, action: .stayAwake), separate: true) == [.batteryHibernateDelay])
        #expect(enabled(Rule(enabled: false, action: .stayAwake), separate: true) == [])
        // These have their own delay, or none.
        #expect(enabled(Rule(action: .sleep), separate: true) == [])
        #expect(enabled(Rule(action: .macOS), separate: true) == [])
    }

    /// Safety: under "Do what macOS does", the guards end staying awake and macOS does the rest.
    @Test func guardsLeaveTheRestToMacOS() {
        func leaves(_ settings: SleepStewardSettings, on variant: MacVariant = .fullPortable) -> Bool {
            visibility(variant, appStatus(settings)).guardsLeaveSleepToMacOS
        }
        let macOSRule = Rule(power: .battery, action: .macOS)
        for variant in [MacVariant.fullPortable, .litePortable] {
            #expect(!leaves(SleepStewardSettings(), on: variant))
            #expect(leaves(SleepStewardSettings(enabled: false), on: variant))
            #expect(leaves(SleepStewardSettings(rules: [macOSRule]), on: variant))
        }
        #expect(!leaves(SleepStewardSettings(rules: [Rule(enabled: false, action: .macOS)])))
        #expect(!leaves(SleepStewardSettings(battery: PowerSourceProfile(enabled: false))))
        #expect(leaves(SleepStewardSettings(separateBatterySettings: true, battery: PowerSourceProfile(enabled: false))))
    }

    @Test func menuBarSettingsNeedTheIcon() {
        let hidden = visibility(.fullPortable, icon: false)
        #expect(hidden.isEnabled(.menuBarIcon))
        for setting in [Setting.menuBarIconStyle, .timeLeft, .badgeAnimation] {
            #expect(hidden.shows(setting))
            #expect(!hidden.isEnabled(setting))
        }
    }

    /// Lite: a closed Mac stays awake only with the adapter and a screen, so the rule takes both.
    @Test func onlyALiteStayAwakeRuleLocksItsConditions() {
        for variant in MacVariant.all {
            for action in Rule.Action.allCases {
                #expect(visibility(variant).locksPowerAndScreen(for: action)
                    == (!variant.hasBackgroundService && action == .stayAwake))
            }
        }
    }
}

/// "A hidden setting does nothing": the same Mac, with and without a change of the setting, takes
/// the same decisions (`PowerController`, hence `SleepPolicy`).
@Suite struct HiddenSettingsTests {
    /// Another value of the setting; nil for those the service does not have.
    private static func change(_ setting: Setting, in settings: inout SleepStewardSettings) -> Bool {
        switch setting {
        case .lidAction: settings.enabled = false
        case .hibernateDelay: settings.hibernateDelayMinutes = 15
        case .separateBattery:
            settings.separateBatterySettings.toggle()
            settings.battery.enabled = false
        case .batteryLidAction: settings.battery.enabled = false
        case .batteryHibernateDelay: settings.battery.hibernateDelayMinutes = 5
        case .keepScreensOn: settings.keepScreensOn = true
        case .agents: settings.keepAwakeForAgents = false
        case .watchedApps: settings.watchedApps = [videoApp]
        case .rules: settings.rules = [Rule(power: .adapter, action: .stayAwake), Rule(power: .battery, action: .macOS)]
        case .ruleHibernateDelay: settings.rules = settings.rules.map { rule in
            var rule = rule
            rule.hibernateDelayMinutes = 30
            return rule
        }
        case .heatGuard: settings.heatGuard = false
        case .onlyWhileCharging: settings.onlyWhileCharging = true
        case .longestTime: settings.maxAwakeHours = 2
        case .batteryFloor: settings.batteryFloorPercent = 50
        case .lowBatteryHibernation: settings.lowBatteryHibernation.toggle()
        case .lowBatteryLevel: settings.lowBatteryPercent = 45
        default: return false
        }
        return true
    }

    private static let bases = [
        SleepStewardSettings(),
        SleepStewardSettings(separateBatterySettings: true, battery: PowerSourceProfile(hibernateDelayMinutes: 120),
                             lowBatteryHibernation: true),
        SleepStewardSettings(rules: [Rule(display: .notConnected, action: .sleep, hibernateDelayMinutes: 10)]),
    ]

    private enum Work: CaseIterable { case none, agents, apps, session }

    /// What the Mac is asked to do in every situation: power source and screen, work, then the
    /// lid closed (portable), a sleep, a hot Mac and 13 hours.
    private static func trace(_ chosen: SleepStewardSettings, on variant: MacVariant) -> [String] {
        let settings = variant.hasBackgroundService ? chosen : chosen.limitedToStoreEdition
        let contexts = variant.hasLid
            ? [PowerContext(externalDisplay: true), PowerContext(),
               PowerContext(onPowerAdapter: false, batteryPercent: 76), PowerContext(onPowerAdapter: false, batteryPercent: 40),
               PowerContext(onPowerAdapter: false, batteryPercent: 8)]
            : [PowerContext(externalDisplay: true)]
        var trace: [String] = []
        for context in contexts {
            for work in Work.allCases {
                for hot in [false, true] {
                    let e = FakeEffects()
                    // `StoreEffects` always says there is a lid; a desktop's never closes.
                    e.hasLid = variant.hasLid || !variant.hasBackgroundService
                    e.hibernateMode = variant.hasLid ? 3 : 0
                    e.context = context
                    let c = PowerController(settings: settings, effects: e, store: MemoryStore())
                    c.start()
                    func note(_ step: String) {
                        // Without root, `StoreEffects` holds an idle-sleep assertion in both cases.
                        let held = variant.hasBackgroundService
                            ? "idle=\(String(describing: e.idleSleepReason)) disabled=\(e.sleepDisabled)"
                            : "held=\(e.idleSleepPrevented || e.sleepDisabled)"
                        trace.append("\(context) \(work) hot=\(hot) \(step): awake=\(c.keepingAwake) \(held) screens=\(e.displaySleepPrevented) sleeps=\(e.sleepDelays) mode=\(String(describing: e.hibernateMode)) wakes=\(e.scheduled)")
                    }
                    switch work {
                    case .none: break
                    case .agents: c.agentsChanged(working: variant.hasBackgroundService)
                    // The tracker only reports the apps of the settings.
                    case .apps: c.appsChanged(working: !settings.watchedApps.isEmpty)
                    case .session: c.startSession(until: nil)
                    }
                    note("start")
                    if variant.hasLid { closeLid(c, e) }
                    if !e.sleepDelays.isEmpty { c.systemWillSleep() }
                    note("lid")
                    if hot {
                        e.context.thermalPressure = true
                        c.conditionsChanged(trigger: "hot")
                        e.advance(10)
                        note("hot")
                    }
                    for _ in 0..<13 { e.advance(3600) }
                    note("13 h")
                    c.systemWillSleep()
                    // What is held no longer matters once asleep: only the planned wake.
                    trace.append("asleep: mode=\(String(describing: e.hibernateMode)) wakes=\(e.scheduled)")
                    e.lidClosed = false
                    c.systemDidWake()
                    e.advance(120)
                    note("awake again")
                }
            }
        }
        return trace
    }

    private static func status(_ settings: SleepStewardSettings, _ variant: MacVariant) -> DaemonStatus {
        variant.hasLid ? appStatus(settings) : adopted(settings)
    }

    @Test(arguments: MacVariant.all)
    func doNothing(variant: MacVariant) {
        for base in Self.bases {
            let reference = Self.trace(base, on: variant)
            for setting in Setting.allCases where !visibility(variant, Self.status(base, variant)).shows(setting) {
                // On a desktop, both are kept or stored by the app: "When I close the lid" stays on
                // (`AppModel.turnOnWithoutLid`) and the delay holds the hybrid sleep switch.
                if variant == .fullDesktop, setting == .lidAction || setting == .hibernateDelay { continue }
                var changed = base
                guard Self.change(setting, in: &changed) else { continue }
                let difference = zip(reference, Self.trace(changed, on: variant)).first { $0 != $1 }
                #expect(difference == nil, "\(setting): \(String(describing: difference))")
            }
        }
    }

    /// The other way round, so that the test above cannot pass for want of a situation.
    @Test(arguments: MacVariant.all)
    func shownSettingsDoSomething(variant: MacVariant) {
        for setting in Setting.allCases {
            var probe = SleepStewardSettings()
            guard Self.change(setting, in: &probe) else { continue }
            let bases = Self.bases.filter { visibility(variant, Self.status($0, variant)).shows(setting) }
            guard !bases.isEmpty else { continue }
            #expect(bases.contains { base in
                var changed = base
                _ = Self.change(setting, in: &changed)
                return Self.trace(base, on: variant) != Self.trace(changed, on: variant)
            }, "\(setting)")
        }
    }
}
