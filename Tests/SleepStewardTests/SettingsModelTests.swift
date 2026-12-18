@testable import SleepStewardAppCore
@testable import SleepStewardShared
import Foundation
import Testing

@Suite struct SettingsModelTests {
    @Test func batteryFloorCanBeTurnedOff() throws {
        let off = SleepStewardSettings(batteryFloorPercent: SleepStewardSettings.noBatteryFloor, onlyWhileCharging: false)
        #expect(off.batteryFloorPercent == 0)
        let saved = try JSONDecoder().decode(SleepStewardSettings.self, from: JSONEncoder().encode(off))
        #expect(saved.batteryFloorPercent == 0)
        let empty = PowerContext(onPowerAdapter: false, batteryPercent: 1)
        #expect(SleepPolicy.decide(settings: off, context: empty, agentsWorking: true) == .keepAwake)
    }

    @Test func desktopModeIsZeroOnlyForSleepOnly() {
        let never = SleepStewardSettings.never
        #expect(HibernateMode.desktopMode(delayMinutes: never) == 0)
        for minutes in [0, 5, 60, 240] {
            #expect(HibernateMode.desktopMode(delayMinutes: minutes) == 25)
        }
        #expect(HibernateMode.hybridSleepDelay(60) == 0)
        #expect(HibernateMode.hybridSleepDelay(0) == 0)
        #expect(HibernateMode.hybridSleepDelay(never) == never)
    }
}
