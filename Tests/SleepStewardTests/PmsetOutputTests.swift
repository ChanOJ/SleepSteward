@testable import SleepStewardShared
import Testing

/// `pmset -g` as macOS prints it: captured on a Mac mini (Intel, Macmini8,1, macOS 15.8.3,
/// 2026-12-17). The `sleep` line carries a note about who prevents sleep.
private let macMini = """
System-wide power settings:
 SleepDisabled\t\t1
Currently in use:
 standby              1
 Sleep On Power Button 1
 womp                 0
 hibernatefile        /var/vm/sleepimage
 disksleep            10
 standbydelayhigh     3600
 sleep                1 (sleep prevented by sharingd, SleepStewardDaemon, Claude)
 hibernatemode        25
 displaysleep         10
 standbydelaylow      3600
"""

@Suite struct PmsetOutputTests {
    @Test func readsAValueNextToItsName() {
        #expect(PmsetOutput.integer("hibernatemode", in: macMini) == 25)
        #expect(PmsetOutput.integer("displaysleep", in: macMini) == 10)
        #expect(PmsetOutput.integer("standbydelaylow", in: macMini) == 3600)
    }

    @Test func aNoteAfterTheValueIsIgnored() {
        #expect(PmsetOutput.integer("sleep", in: macMini) == 1)
    }

    @Test func aNameIsMatchedWholeAndWithItsCase() {
        // `sleep` is not `Sleep On Power Button`, nor `disksleep`, nor `displaysleep`.
        #expect(PmsetOutput.integer("Sleep", in: macMini) == nil)
        #expect(PmsetOutput.integer("slee", in: macMini) == nil)
        #expect(PmsetOutput.integer("hibernate", in: macMini) == nil)
    }

    @Test func tabsSeparateTheSystemWideSettings() {
        #expect(PmsetOutput.integer("SleepDisabled", in: macMini) == 1)
    }

    @Test func aMissingNameOrANonNumberIsNil() {
        #expect(PmsetOutput.integer("lidwake", in: macMini) == nil)
        #expect(PmsetOutput.integer("hibernatefile", in: macMini) == nil)
        #expect(PmsetOutput.integer("sleep", in: "") == nil)
    }

    @Test func theFirstLineWins() {
        #expect(PmsetOutput.integer("sleep", in: " sleep 1\n sleep 5") == 1)
    }
}
