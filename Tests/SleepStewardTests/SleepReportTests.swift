import SleepStewardAppCore
import SleepStewardShared
import Foundation
import Testing

private let night = Date(timeIntervalSince1970: 1_000_000)
private let hour: TimeInterval = 3600

private func event(_ after: TimeInterval, _ kind: SleepEvent.Kind, _ battery: Int? = nil, adapter: Bool = false,
                   _ detail: String? = nil) -> SleepEvent {
    SleepEvent(date: night + after, kind: kind, batteryPercent: battery, onPowerAdapter: adapter, detail: detail)
}

private func nightOfSleep(_ length: TimeInterval = 8 * hour + 19 * 60, before: Int? = 80, after: Int? = 78,
                          adapter: Bool = false, hibernated: Bool = true) -> [SleepEvent] {
    [event(-10, .lidClosed, before, adapter: adapter), event(0, .sleep, before, adapter: adapter)]
        + (hibernated ? [event(hour, .hibernate, before, adapter: adapter)] : [])
        + [event(length, .lidOpened, after, adapter: adapter),
           event(length + 1, .wake, after, adapter: adapter, SleepLog.wakeLidOpen)]
}

private func report(_ events: [SleepEvent], at: TimeInterval = 8 * hour + 19 * 60 + 10, last: Date? = nil,
                    minimum: TimeInterval = SleepReport.minimumSleep, portable: Bool = true) -> SleepReport? {
    SleepReport.latest(events: events, now: night + at, lastReported: last, minimumSleep: minimum,
                       portable: portable)
}

@Suite struct SleepReportTests {
    /// The report waits until the service read `pmset -g log` for the wake: before that, the
    /// sleep has the time it was asked for, 15 s before macOS slept (Mac mini, 2.0.1-rc.1: "3 min
    /// asleep" while the journal said "asleep 2m").
    @Test func waitsForThePowerLogTimes() throws {
        var events = [event(-15, .sleepRequested), event(-15, .sleep, 80),
                      event(3 * 60 - 7, .wake, 80, SleepLog.wakeLidOpen)]
        func found(wait: Bool) -> SleepReport? {
            SleepReport.latest(events: events, now: night + 200, lastReported: nil, minimumSleep: 60,
                               portable: false, waitForPowerLog: wait)
        }
        #expect(found(wait: true) == nil)
        #expect(found(wait: false)?.body.hasPrefix("3 min asleep") == true)  // the last look reports anyway
        // The service read the log: the sleep moved to macOS's time, the wake has its dark wakes.
        events[1].date = night
        events[2].darkWakes = 0
        let read = try #require(found(wait: true))
        #expect(read.start == night)
        #expect(read.body.hasPrefix("3 min asleep"))  // 2 min 53 s, rounded as the journal does
        // A sleep ended by the lid with no wake journaled has nothing to wait for.
        #expect(report(nightOfSleep().filter { $0.kind != .wake }) != nil)
        #expect(SleepReport.latest(events: nightOfSleep().filter { $0.kind != .wake }, now: night + 8 * hour + 19 * 60 + 10,
                                   lastReported: nil, waitForPowerLog: true) != nil)
    }

    @Test func afterANight() throws {
        let found = try #require(report(nightOfSleep()))
        #expect(found.start == night)
        #expect(found.hibernated)
        #expect(found.body == "8 h 19 min asleep · \(found.timeRange) · battery 80 % → 78 % (-2 %) · hibernated")
    }

    @Test func onceForEachSleep() throws {
        let first = try #require(report(nightOfSleep()))
        #expect(report(nightOfSleep(), last: first.end) == nil)
        #expect(report(nightOfSleep(), last: first.end - 0.4) == nil)
        #expect(report(nightOfSleep(), last: night - hour) != nil)
    }

    @Test func onlyLongAndRecentSleeps() {
        #expect(report(nightOfSleep(4 * hour - 60), at: 4 * hour) == nil)
        #expect(report(nightOfSleep(4 * hour), at: 4 * hour + 10) != nil)
        #expect(report(nightOfSleep(), at: 10 * hour) == nil)
        #expect(report(nightOfSleep(300), at: 310, minimum: 120) != nil)
    }

    @Test func stillAsleepOrEmpty() {
        #expect(report([event(0, .sleep, 80)]) == nil)
        #expect(report([]) == nil)
    }

    @Test func aShortNapAfterTheNightDoesNotHideIt() {
        let nap = 8 * hour + 19 * 60 + 600
        let events = nightOfSleep() + [event(nap, .sleep, 78), event(nap + 60, .wake, 78, SleepLog.wakeLidOpen)]
        #expect(report(events, at: nap + 70)?.start == night)
    }

    @Test func words() throws {
        let plugged = try #require(report(nightOfSleep(5 * hour, before: 80, after: 80, adapter: true,
                                                       hibernated: false), at: 5 * hour + 10))
        #expect(plugged.body == "5 h asleep · \(plugged.timeRange) · on power adapter, battery 80 %")
        let charged = try #require(report(nightOfSleep(5 * hour, before: 40, after: 90, hibernated: false),
                                          at: 5 * hour + 10))
        #expect(charged.body == "5 h asleep · \(charged.timeRange) · battery 40 % → 90 %")
        let unknown = try #require(report(nightOfSleep(5 * hour, before: nil, after: nil, hibernated: false),
                                          at: 5 * hour + 10))
        #expect(unknown.body == "5 h asleep · \(unknown.timeRange)")
    }

    @Test func longDarkWakesAreNotCountedAsAsleep() throws {
        // MacBook 2026-12-12: 12 h 11 min between the sleep and the wake, 7 h 35 min of it in dark wakes.
        var wake = event(12 * hour + 11 * 60, .wake, 80, adapter: true, SleepLog.wakeLidOpen)
        wake.darkWakeSeconds = 7 * Int(hour) + 35 * 60
        let night = try #require(report([event(0, .sleep, 80, adapter: true), wake], at: 12 * hour + 11 * 60 + 10))
        #expect(night.body == "4 h 36 min asleep · \(night.timeRange) · 7 h 35 min awake in the background · on power adapter, battery 80 %")
        // macOS's own maintenance is not worth a mention.
        wake.darkWakeSeconds = 20 * 60
        let quiet = try #require(report([event(0, .sleep, 80, adapter: true), wake], at: 12 * hour + 11 * 60 + 10))
        #expect(quiet.body == "12 h 11 min asleep · \(quiet.timeRange) · on power adapter, battery 80 %")
    }

    @Test func onADesktopNeitherTheAdapterNorTheBatteryIsMentioned() throws {
        // A desktop Mac: always on power, and no battery to read a percentage from.
        let events = [event(0, .sleep, nil, adapter: true), event(8 * hour, .wake, nil, adapter: true,
                                                                  SleepLog.wakeLidOpen)]
        let desktop = try #require(report(events, at: 8 * hour + 10, portable: false))
        #expect(desktop.body == "8 h asleep · \(desktop.timeRange)")
        let portable = try #require(report(events, at: 8 * hour + 10, portable: true))
        #expect(portable.body == "8 h asleep · \(portable.timeRange) · on power adapter")
    }

    /// Mac mini, 2026-12-17: "147 h 52 min asleep · 9:20-13:12" did not say which days. From 48 h
    /// the duration is in days and hours, rounded to the hour; below, unchanged.
    @Test func longSleepsCountInDays() {
        #expect(SleepReport.duration(147 * hour + 52 * 60) == "6 d 4 h")
        #expect(SleepReport.duration(48 * hour) == "2 d")
        #expect(SleepReport.duration(71 * hour + 40 * 60) == "3 d")
        #expect(SleepReport.duration(47 * hour + 59 * 60) == "47 h 59 min")
        #expect(SleepReport.duration(8 * hour + 19 * 60) == "8 h 19 min")
    }

    /// Mac mini, 2026-12-20: 14:07:45-14:10:44 read "2 min asleep" next to "14:07-14:10": minutes
    /// are rounded to the nearest, not down.
    @Test func minutesRoundToTheNearest() {
        #expect(SleepReport.duration(2 * 60 + 59) == "3 min")
        #expect(SleepReport.duration(2 * 60 + 29) == "2 min")
        #expect(SleepReport.duration(59 * 60 + 40) == "1 h")
        #expect(SleepReport.duration(8 * hour + 19 * 60 + 31) == "8 h 20 min")
        // "Immediately" reports a Sleep Now of 23 s: never "0 min" (MacBook, 2026-12-20).
        #expect(SleepReport.duration(23) == "1 min")
    }

    /// From 24 h the range names the days, in the person's date and time format; a night keeps
    /// the times alone.
    @Test func longSleepsNameTheirDays() throws {
        let long = try #require(report([event(0, .sleep, nil, adapter: true),
                                        event(30 * hour, .wake, nil, adapter: true, SleepLog.wakeLidOpen)],
                                       at: 30 * hour + 10, portable: false))
        #expect(long.timeRange == long.start.formatted(SleepReport.dayAndTime) + " - "
            + long.end.formatted(SleepReport.dayAndTime))
        #expect(long.body == "30 h asleep · \(long.timeRange)")
        let night = try #require(report([event(0, .sleep, nil, adapter: true),
                                         event(23 * hour, .wake, nil, adapter: true, SleepLog.wakeLidOpen)],
                                        at: 23 * hour + 10, portable: false))
        #expect(night.timeRange == night.start.formatted(date: .omitted, time: .shortened) + "-"
            + night.end.formatted(date: .omitted, time: .shortened))
    }
}
