// macOS's "Require password after screen saver begins or display is turned off" (System Settings >
// Lock Screen). Sleep Steward shows it instead of locking on sleep itself.

import Foundation

public enum ScreenLockDelay: Equatable, Sendable {
    case immediate
    case after(seconds: Int)
    case off
    /// Not read, or an answer not understood.
    case unknown

    /// From `sysadminctl -screenLock status`, which answers on standard error ("2026-12-18
    /// 15:45:45.149 sysadminctl[14962:2935770] screenLock delay is 5 seconds", seen 2026-12-18).
    /// The "screenLock delay is immediate" and "screenLock is off" wordings come from the binary's
    /// strings, not seen printed yet.
    public init(sysadminctlOutput output: String) {
        if let match = output.firstMatch(of: #/screenLock delay is (\d+) seconds/#), let seconds = Int(match.1) {
            self = seconds == 0 ? .immediate : .after(seconds: seconds)
        } else if output.contains("screenLock delay is immediate") {
            self = .immediate
        } else if output.contains("screenLock is off") {
            self = .off
        } else {
            self = .unknown
        }
    }

    /// Whether people who had "Lock the screen when your Mac sleeps" on (removed in 2.1.0) get a
    /// one-time warning: the switch locked at once, a delay up to a minute is close enough.
    public var warnsFormerLockUser: Bool {
        switch self {
        case .immediate: false
        case .after(let seconds): seconds > 60
        case .off, .unknown: true
        }
    }
}
