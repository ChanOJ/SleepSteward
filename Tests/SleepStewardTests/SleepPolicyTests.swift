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
}
