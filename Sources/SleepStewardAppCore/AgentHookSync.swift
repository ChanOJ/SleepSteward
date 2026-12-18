/// What an account's app does with its agent hooks at each check: they follow "Stay awake while
/// AI agents work", which is common to every account of the Mac.
public enum AgentHookSync: Equatable, Sendable {
    case install
    case remove
    case none

    /// - Parameters:
    ///   - switchOn: the service's setting; nil when the service did not answer (an update, a
    ///     takeover): then nothing is removed on a guess.
    ///   - requested: the switch as this app last set it, while the service has not caught up.
    ///   - states: this account's hooks, one per agent.
    public static func action(switchOn: Bool?, requested: Bool?, states: [AgentHookSettings.State]) -> AgentHookSync {
        guard let switchOn else { return .none }
        if requested ?? switchOn {
            return states.contains(.notInstalled) ? .install : .none
        }
        // Removed only once the service says off and no change of this app is on its way.
        guard !switchOn, requested == nil else { return .none }
        return states.contains(where: { $0 == .installed || $0 == .outdated }) ? .remove : .none
    }
}
