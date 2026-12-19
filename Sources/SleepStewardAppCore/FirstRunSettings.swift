import SleepStewardShared

/// What the first-run assistant's choices do to the settings, as one change: two changes built
/// from the same settings (the service answers later) overwrote each other.
public enum FirstRunSettings {
    /// - Parameters:
    ///   - hibernateDelayMinutes: nil keeps the settings' delay (a desktop Mac: the service's choice
    ///     of hybrid sleep at takeover).
    ///   - aiApps: the AI apps found on this Mac (watched when the agents switch is on).
    ///   - screenRule: stay awake with a screen, on battery too (the "screen" choice).
    public static func apply(keepAwakeForAgents: Bool, enabled: Bool, hibernateDelayMinutes: Int?,
                             screenRule: Bool, aiApps: [WatchedApp], isAI: (WatchedApp) -> Bool,
                             to settings: inout SleepStewardSettings) {
        setKeepAwakeForAgents(keepAwakeForAgents, aiApps: aiApps, isAI: isAI, in: &settings)
        settings.enabled = enabled
        settings.chosenAtFirstRun = true
        if let hibernateDelayMinutes { settings.hibernateDelayMinutes = hibernateDelayMinutes }
        if screenRule {
            // Like most clamshell apps: awake with a screen, on battery too (within the battery
            // floor and heat guards); the idle delay of macOS still applies.
            settings.rules.append(Rule(display: .connected, action: .stayAwake))
        }
    }

    /// The assistant asks its settings questions unless an account already chose them: the
    /// settings are common to the Mac (owner, 2026-12-18). nil: the service did not answer yet.
    public static func asksSettings(_ settings: SleepStewardSettings?) -> Bool {
        settings?.chosenAtFirstRun != true
    }

    /// The assistant's choices replace the settings only when no account chose them, or after
    /// this account's reset: a second account's welcome never overwrites them, whatever step it
    /// reached.
    public static func appliesChoices(to settings: SleepStewardSettings?, afterReset: Bool) -> Bool {
        afterReset || asksSettings(settings)
    }

    /// "Stay awake while AI agents work": watches the AI apps that have no hook (Ollama, LM
    /// Studio...) or forgets them.
    public static func setKeepAwakeForAgents(_ on: Bool, aiApps: [WatchedApp], isAI: (WatchedApp) -> Bool,
                                             in settings: inout SleepStewardSettings) {
        settings.keepAwakeForAgents = on
        if on {
            for app in aiApps where !settings.watchedApps.contains(where: { $0.watchesTheSame(as: app) }) {
                settings.watchedApps.append(app)
            }
        } else {
            settings.watchedApps.removeAll(where: isAI)
        }
    }
}
