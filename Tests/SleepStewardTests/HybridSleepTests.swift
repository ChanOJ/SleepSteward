import SleepStewardAppCore
import SleepStewardShared
import Testing

private func status(delay: Int = 0, mode: Int? = HibernateMode.hibernate, original: Int? = 0) -> DaemonStatus {
    DaemonStatus(version: "2.1.0", settings: SleepStewardSettings(hibernateDelayMinutes: delay), phase: .idle,
                 pendingWake: nil, lidClosed: false, sleepDisabled: false, hibernateMode: mode,
                 desktopOriginalHibernateMode: original)
}

@Suite struct HybridSleepTests {
    @Test func neverAvailableOnAPortable() {
        #expect(!HybridSleep.isAvailable(hasLid: true, status: status()))
        #expect(!HybridSleep.isChosen(hasLid: true, status: status()))
        #expect(!HybridSleep.isActive(hasLid: true, status: status()))
    }

    @Test func notAvailableOnADesktopWithoutAnOriginalMode() {
        #expect(!HybridSleep.isAvailable(hasLid: false, status: status(original: nil)))
        #expect(!HybridSleep.isAvailable(hasLid: false, status: nil))
        #expect(!HybridSleep.isChosen(hasLid: false, status: status(original: nil)))
        #expect(HybridSleep.isAvailable(hasLid: false, status: status()))
    }

    @Test func chosenUnlessTheDelayIsNever() {
        #expect(HybridSleep.isChosen(hasLid: false, status: status(delay: 0)))
        #expect(!HybridSleep.isChosen(hasLid: false, status: status(delay: SleepStewardSettings.never)))
    }

    @Test func activeNeedsHibernateMode25() {
        #expect(HybridSleep.isActive(hasLid: false, status: status(delay: 0, mode: HibernateMode.hibernate)))
        #expect(!HybridSleep.isActive(hasLid: false, status: status(delay: 0, mode: 0)))
        #expect(!HybridSleep.isActive(hasLid: false, status: status(delay: 0, mode: nil)))
        #expect(!HybridSleep.isActive(hasLid: false, status: status(delay: SleepStewardSettings.never)))
    }

    @Test func settingsDelay() {
        #expect(HybridSleep.settingsDelay(on: true) == 0)
        #expect(HybridSleep.settingsDelay(on: false) == SleepStewardSettings.never)
    }
}
