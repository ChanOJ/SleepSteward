import SleepStewardShared

// "Hybrid sleep" on desktop Macs: `hibernatemode` 25 (on) or 0 (off), set by the daemon. App only:
// what the settings, summary and menu show.

public enum HybridSleep {
    /// A desktop Mac the daemon took over (it recorded the original `hibernatemode`).
    public static func isAvailable(hasLid: Bool, status: DaemonStatus?) -> Bool {
        !hasLid && status?.desktopOriginalHibernateMode != nil
    }

    /// The switch is on: the daemon stores it as any delay other than `never`.
    public static func isChosen(hasLid: Bool, status: DaemonStatus?) -> Bool {
        guard isAvailable(hasLid: hasLid, status: status), let status else { return false }
        return status.settings.hibernateDelayMinutes != SleepStewardSettings.never
    }

    /// Chosen and really in effect: another tool may have set another mode since.
    public static func isActive(hasLid: Bool, status: DaemonStatus?) -> Bool {
        isChosen(hasLid: hasLid, status: status) && status?.hibernateMode == HibernateMode.hibernate
    }

    /// The hibernation delay that stores the switch.
    public static func settingsDelay(on: Bool) -> Int {
        on ? 0 : SleepStewardSettings.never
    }
}
