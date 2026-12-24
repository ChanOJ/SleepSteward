import Foundation
import SleepStewardAppCore

/// The plain-words sentences of the menu, the menu bar icon and the settings window: written and
/// tested in `StatusText` (`SleepStewardAppCore`), with this Mac's values.
extension AppModel {
    var texts: StatusText {
        StatusText(variant: Mac.variant, serviceState: serviceState, status: status,
                   // Only the Mac App Store edition's lid line depends on it.
                   externalDisplay: !Edition.current.hasBackgroundService && Mac.externalDisplayConnected,
                   agentHooksInstalled: agentHooksInstalled, aiAppNames: KnownApps.aiNames,
                   sleepBlockers: sleepBlockers,
                   neverSleepsWhenInactive: systemState?.neverSleepsWhenInactive ?? false, awakeSince: awakeSince, now: Date())
    }

    /// One-line status for the menu and the settings window.
    var statusLine: String { texts.statusLine }
    /// Menu bar icon state (spec H1).
    var iconState: MenuBarIconState { texts.iconState }
    /// Short time left next to the icon.
    var sessionTimeLeft: String? { texts.sessionTimeLeft }
    var sessionLine: String? { texts.sessionLine }
    /// The live sentence at the top of the General tab (spec section 5).
    var summary: String { texts.summary }

    /// Keeps `awakeSince` while the icon says the Mac is kept awake: the session's or the first
    /// agent's start when known, else the first status that showed it.
    func updateAwakeSince() {
        guard case .awake = iconState else {
            if awakeSince != nil { awakeSince = nil }
            return
        }
        guard awakeSince == nil else { return }
        awakeSince = texts.awakeStart
    }

    /// "Immediately", "After 5 minutes", "After 1 hour", "Never".
    static func delayTitle(_ minutes: Int) -> String {
        switch minutes {
        case ..<0: String(localized: "Never")
        case 0: String(localized: "Immediately")
        case 60: String(localized: "After 1 hour")
        case let m where m % 60 == 0: String(localized: "After \(m / 60) hours")
        default: String(localized: "After \(minutes) minutes")
        }
    }
}
