/// Tells a full wake (the person is here) from a dark wake in the Mac App Store edition.
///
/// macOS sends "has powered on" about 100 ms before "System Capabilities" shows the screen, and
/// sends it once: read then, a wake by the person looks like a dark wake (MacBook, macOS 27.3,
/// 2026-12-30). `NSWorkspace.didWakeNotification`, sent for full wakes only, completes it. Each
/// full wake is reported once, whichever signal comes first.
public struct WakeSignals {
    private var fullWakeReported = true

    public init() {}

    public mutating func willSleep() { fullWakeReported = false }

    /// "Has powered on". Returns the `fullWake` to report, nil when there is nothing to report.
    public mutating func poweredOn(fullWake: Bool) -> Bool? {
        guard !fullWakeReported else { return nil }
        fullWakeReported = fullWake
        return fullWake
    }

    /// `NSWorkspace.didWakeNotification`. Returns true when the full wake is still to report.
    public mutating func workspaceDidWake() -> Bool? {
        guard !fullWakeReported else { return nil }
        fullWakeReported = true
        return true
    }
}
