@testable import SleepStewardAppCore
import Testing

/// Each account's hooks follow the common switch, both ways; never on a guess.
@Suite struct AgentHookSyncTests {
    @Test func installsMissingWhileOn() {
        #expect(AgentHookSync.action(switchOn: true, requested: nil, states: [.installed, .notInstalled]) == .install)
        #expect(AgentHookSync.action(switchOn: false, requested: true, states: [.notInstalled]) == .install)
    }

    @Test func removesWhileOffWhenAnswered() {
        #expect(AgentHookSync.action(switchOn: false, requested: nil, states: [.installed, .notFound]) == .remove)
        #expect(AgentHookSync.action(switchOn: false, requested: nil, states: [.outdated]) == .remove)
    }

    @Test func keepsHooksWhenServiceSilent() {
        #expect(AgentHookSync.action(switchOn: nil, requested: false, states: [.installed]) == .none)
        #expect(AgentHookSync.action(switchOn: nil, requested: nil, states: [.installed]) == .none)
    }

    @Test func waitsForTheSwitchsOwnChange() {
        #expect(AgentHookSync.action(switchOn: false, requested: true, states: [.installed]) == .none)
        #expect(AgentHookSync.action(switchOn: false, requested: false, states: [.installed]) == .none)
    }

    @Test func nothingToDo() {
        #expect(AgentHookSync.action(switchOn: false, requested: nil, states: [.notInstalled, .notFound]) == .none)
        #expect(AgentHookSync.action(switchOn: true, requested: nil, states: [.installed, .notFound]) == .none)
    }
}
