@testable import SleepStewardAppCore
@testable import SleepStewardShared
import Foundation
import Testing

@Suite struct SleepPolicyTests {
    private func decide(_ s: SleepStewardSettings, _ context: PowerContext = PowerContext(), agents: Bool = false) -> LidDecision {
        SleepPolicy.decide(settings: s, context: context, agentsWorking: agents)
    }

    /// "When I close the lid: Do what macOS does" in General is the lid only (owner, 2026-12-22):
    /// agents, apps, sessions, rules and the battery settings still apply.
    @Test func generalDoWhatMacOSDoesIsTheLidOnly() {
        let off = SleepStewardSettings(enabled: false)
        #expect(decide(off) == .leaveAlone(reason: "off on power adapter"))
        #expect(decide(off, agents: true) == .keepAwake)
        var battery = SleepStewardSettings(enabled: false, separateBatterySettings: true,
                                           battery: PowerSourceProfile(enabled: true, hibernateDelayMinutes: 5))
        #expect(decide(battery, PowerContext(onPowerAdapter: false, batteryPercent: 80))
            == .sleep(hibernateAfter: 300, reason: "lid closed"))
        battery.rules = [Rule(power: .adapter, action: .sleep, hibernateDelayMinutes: 0)]
        #expect(decide(battery) == .sleep(hibernateAfter: 0, reason: "lid closed"))
    }

    /// Work wins over "Do what macOS does" (owner, 2026-12-22): the texts of agents, apps and Stay
    /// Awake promise it. The guards still end it, with no hibernation (macOS would not hibernate).
    @Test func workWinsOverDoWhatMacOSDoes() {
        let s = SleepStewardSettings(separateBatterySettings: true,
                                     battery: PowerSourceProfile(enabled: false, hibernateDelayMinutes: 5))
        let onBattery = PowerContext(onPowerAdapter: false, batteryPercent: 80)
        #expect(decide(s, onBattery) == .leaveAlone(reason: "off on battery"))
        #expect(decide(s, onBattery, agents: true) == .keepAwake)
        #expect(SleepPolicy.decide(settings: s, context: onBattery, agentsWorking: false, sessionActive: true) == .keepAwake)
        #expect(SleepPolicy.decide(settings: s, context: onBattery, agentsWorking: false, appsWorking: true) == .keepAwake)
        var hot = onBattery
        hot.thermalPressure = true
        #expect(decide(s, hot, agents: true) == .sleep(hibernateAfter: nil, reason: "Mac too hot"))
        #expect(SleepPolicy.decide(settings: s, context: onBattery, agentsWorking: true, mayStayAwake: false)
            == .leaveAlone(reason: "off on battery"))
    }

    @Test func basics() {
        #expect(decide(SleepStewardSettings(hibernateDelayMinutes: 5)) == .sleep(hibernateAfter: 300, reason: "lid closed"))
        #expect(decide(SleepStewardSettings(hibernateDelayMinutes: -1)) == .sleep(hibernateAfter: nil, reason: "lid closed"))
        #expect(decide(SleepStewardSettings(), agents: true) == .keepAwake)
    }

    @Test func batteryGuardsOnlyOnBattery() {
        // With the guard on, staying awake with the lid closed needs the power adapter.
        #expect(decide(SleepStewardSettings(onlyWhileCharging: true), PowerContext(onPowerAdapter: false, batteryPercent: 90), agents: true)
            == .sleep(hibernateAfter: 3600, reason: "on battery"))
        let onBattery = SleepStewardSettings(onlyWhileCharging: false)
        #expect(decide(onBattery, PowerContext(onPowerAdapter: false, batteryPercent: 19), agents: true)
            == .sleep(hibernateAfter: 3600, reason: "battery below 20 %"))
        #expect(decide(onBattery, PowerContext(onPowerAdapter: false, batteryPercent: 20), agents: true)
            == .keepAwake)
        #expect(decide(SleepStewardSettings(), PowerContext(onPowerAdapter: true, batteryPercent: 5), agents: true)
            == .keepAwake)
    }

    @Test func lowBatteryWinsOverAgents() {
        let s = SleepStewardSettings(lowBatteryHibernation: true, lowBatteryPercent: 30, onlyWhileCharging: false)
        #expect(decide(s, PowerContext(onPowerAdapter: false, batteryPercent: 30), agents: true)
            == .sleep(hibernateAfter: 0, reason: "battery at 30 %"))
        // On power adapter the level does not matter.
        #expect(decide(s, PowerContext(onPowerAdapter: true, batteryPercent: 10)) == .sleep(hibernateAfter: 3600, reason: "lid closed"))
    }

    // MARK: Every combination (review 2026-12-22)

    private struct Case: CustomStringConvertible {
        var enabled: Bool, adapter: Bool, display: Bool, hot: Bool, onlyWhileCharging: Bool
        var percent: Int, work: Int, mayStayAwake: Bool, timeUp: Bool

        var settings: SleepStewardSettings {
            SleepStewardSettings(enabled: enabled, hibernateDelayMinutes: 5, onlyWhileCharging: onlyWhileCharging)
        }
        var context: PowerContext {
            PowerContext(onPowerAdapter: adapter, batteryPercent: percent, thermalPressure: hot, externalDisplay: display)
        }
        var working: Bool { work != 0 }
        /// A Safety guard ends staying awake (defaults: heat guard on, battery floor 20 %).
        var guardTrips: Bool {
            timeUp || hot || (!adapter && (onlyWhileCharging || percent < 20))
        }
        var decision: LidDecision {
            SleepPolicy.decide(settings: settings, context: context, agentsWorking: work == 1,
                               sessionActive: work == 3, agentTimeUp: timeUp, mayStayAwake: mayStayAwake,
                               appsWorking: work == 2)
        }
        var description: String {
            "enabled \(enabled) adapter \(adapter) display \(display) hot \(hot) charging-only \(onlyWhileCharging) "
                + "\(percent) % work \(work) mayStayAwake \(mayStayAwake) timeUp \(timeUp)"
        }
    }

    /// 1 536 cases: lid action x power x screen x heat x "only on adapter" x battery level x work
    /// (none, agents, apps, session) x "the Mac is going to sleep anyway" x time limit.
    private static var cases: [Case] {
        var all: [Case] = []
        let bools = [false, true]
        for enabled in bools { for adapter in bools { for display in bools { for hot in bools {
            for only in bools { for percent in [80, 15] { for work in 0...3 { for may in bools { for timeUp in bools {
                all.append(Case(enabled: enabled, adapter: adapter, display: display, hot: hot, onlyWhileCharging: only,
                                percent: percent, work: work, mayStayAwake: may, timeUp: timeUp))
            } } } } }
        } } } }
        return all
    }

    /// What each setting's label promises, checked on every combination.
    @Test func everyCombinationDoesWhatTheLabelsSay() {
        for c in Self.cases {
            let staysAwake = c.working && c.mayStayAwake
            switch c.decision {
            case .keepAwake:
                // Only for work, never past a guard, never when the Mac is going to sleep anyway.
                #expect(staysAwake && !c.guardTrips, "\(c)")
            case .leaveAlone(let reason):
                // Only with "Do what macOS does"; with work, only a guard lets go, and only where
                // macOS itself keeps the Mac awake (a screen and the power adapter).
                #expect(!c.enabled, "\(c)")
                if staysAwake {
                    #expect(c.guardTrips && c.display && c.adapter && Notice.Reason(decisionReason: reason) != nil, "\(c)")
                }
            case .sleep(let after, let reason):
                if c.enabled {
                    // "Sleep": always the General delay; a guard's reason only when it ended work.
                    #expect(after == 300, "\(c)")
                    #expect((reason == "lid closed") == !(staysAwake && c.guardTrips), "\(c)")
                } else {
                    // "Do what macOS does" sleeps only when a guard ends work, and never hibernates.
                    #expect(staysAwake && c.guardTrips && !(c.display && c.adapter) && after == nil, "\(c)")
                }
            }
        }
    }

    /// "Hibernate when the battery is low" comes before everything, in every combination.
    @Test func lowBatteryHibernationWinsInEveryCombination() {
        for c in Self.cases {
            var s = c.settings
            s.lowBatteryHibernation = true
            s.lowBatteryPercent = 20
            let decision = SleepPolicy.decide(settings: s, context: c.context, agentsWorking: c.work == 1,
                                              sessionActive: c.work == 3, agentTimeUp: c.timeUp,
                                              mayStayAwake: c.mayStayAwake, appsWorking: c.work == 2)
            let low = !c.adapter && c.percent <= 20
            #expect((decision == .sleep(hibernateAfter: 0, reason: "battery at \(c.percent) %")) == low, "\(c)")
        }
    }

    /// The Store edition's limits, in every combination: no hibernation, and on battery nothing
    /// stays awake with the lid closed.
    @Test func storeEditionLimitsHoldInEveryCombination() {
        for c in Self.cases {
            let s = c.settings.limitedToStoreEdition
            let decision = SleepPolicy.decide(settings: s, context: c.context, agentsWorking: c.work == 1,
                                              sessionActive: c.work == 3, agentTimeUp: c.timeUp,
                                              mayStayAwake: c.mayStayAwake, appsWorking: c.work == 2)
            if case .sleep(let after, _) = decision { #expect(after == nil, "\(c)") }
            if !c.adapter { #expect(decision != .keepAwake, "\(c)") }
            // Agents and watched apps do not exist there: only a session keeps it awake.
            if c.work == 1 { #expect(decision != .keepAwake, "\(c)") }
        }
    }
}
