import Foundation

/// The "Sleep report" picker (owner, 2026-12-20): Never, Immediately, or after a time asleep, as the
/// hibernation delay. Stored in two keys kept from 2.0.x: the on/off switch, and the minimum sleep
/// in minutes, absent until chosen (4 hours, the former fixed minimum).
public enum SleepReportDelay {
    /// Picker values in minutes: -1 is Never (the report off), 0 Immediately (every sleep).
    public static let standardChoices = [-1, 0, 5, 15, 30, 60, 120, 240, 480]
    public static let defaultMinutes = 240

    /// The standard choices, plus the current value if it was set some other way.
    public static func choices(current: Int) -> [Int] {
        standardChoices.contains(current) ? standardChoices : (standardChoices + [current]).sorted()
    }

    /// What the picker shows.
    public static func shown(enabled: Bool, storedMinutes: Int?) -> Int {
        enabled ? minutes(storedMinutes) : -1
    }

    /// The shortest sleep reported, in seconds.
    public static func minimumSleep(storedMinutes: Int?) -> TimeInterval {
        TimeInterval(minutes(storedMinutes) * 60)
    }

    private static func minutes(_ stored: Int?) -> Int {
        guard let stored, stored >= 0 else { return defaultMinutes }
        return stored
    }
}
