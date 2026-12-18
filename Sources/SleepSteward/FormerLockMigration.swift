#if !APPSTORE
import Foundation
import os
import SleepStewardAppCore
import SleepStewardShared

private let logger = Logger(subsystem: SleepStewardID.appBundleID, category: "lock")

/// "Lock the screen when your Mac sleeps" was removed in 2.1.0: macOS's own "Require password after
/// screen saver begins or display is turned off" does it. People who had the switch on are warned
/// once when macOS would not ask for the password soon after sleep.
enum FormerLockMigration {
    @MainActor
    static func run(notifier: Notifier) async {
        let defaults = UserDefaults.standard
        guard !Main.isDevelopmentRun, defaults.bool(forKey: DefaultsKey.lockBeforeSleep) else { return }
        // Removed first, so that it runs once even if the notification cannot be posted.
        defaults.removeObject(forKey: DefaultsKey.lockBeforeSleep)
        let delay = await SystemProbe.screenLockDelay()
        logger.notice("former lock on sleep: macOS screen lock \(String(describing: delay), privacy: .public)")
        if delay.warnsFormerLockUser { notifier.formerLockUnprotected() }
    }
}
#endif
