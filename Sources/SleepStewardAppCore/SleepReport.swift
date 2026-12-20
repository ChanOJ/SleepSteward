// "Sleep report" (spec B5): after a long sleep, how long it lasted and what it cost the battery,
// from the sleep journal. Pure logic and words: the app posts the notification.

import SleepStewardShared
import Foundation

public struct SleepReport: Equatable, Sendable {
    public var start: Date
    public var end: Date
    public var batteryBefore: Int?
    public var batteryAfter: Int?
    /// On power adapter when the Mac went to sleep and when it woke.
    public var onPowerAdapter: Bool
    public var hibernated: Bool
    /// A portable Mac has a battery and a lid; a desktop's report says neither.
    public var portable: Bool
    /// Time spent in dark wakes (display off, CPU on) during the sleep, in seconds.
    public var darkWakeSeconds: TimeInterval = 0

    /// Shorter sleeps are not reported.
    public static let minimumSleep: TimeInterval = 4 * 3600
    /// A wake older than this is not news any more.
    public static let maximumAge: TimeInterval = 3600
    /// Dark wakes are named from this much on: macOS's own maintenance takes seconds to minutes.
    public static let darkWakeShown: TimeInterval = 30 * 60

    public init(start: Date, end: Date, batteryBefore: Int?, batteryAfter: Int?, onPowerAdapter: Bool,
                hibernated: Bool, portable: Bool = true, darkWakeSeconds: TimeInterval = 0) {
        self.start = start
        self.end = end
        self.batteryBefore = batteryBefore
        self.batteryAfter = batteryAfter
        self.onPowerAdapter = onPowerAdapter
        self.hibernated = hibernated
        self.portable = portable
        self.darkWakeSeconds = darkWakeSeconds
    }

    /// The newest long sleep that ended recently and after `lastReported` (the end of the sleep
    /// reported last).
    /// - Parameter waitForPowerLog: nil while the service has not read `pmset -g log` for the wake
    ///   that ended it yet (`powerLogRead`): the sleep still has the time it was asked for, which
    ///   can be 15 s or more before macOS slept ("3 min asleep" against "asleep 2m" in the journal,
    ///   Mac mini, 2.0.1-rc.1).
    public static func latest(events: [SleepEvent], now: Date, lastReported: Date?,
                              minimumSleep: TimeInterval = Self.minimumSleep,
                              portable: Bool = true, waitForPowerLog: Bool = false) -> SleepReport? {
        for session in SleepLog.sessions(from: events) {
            guard let end = session.end, end.timeIntervalSince(session.start) >= minimumSleep,
                  now.timeIntervalSince(end) < maximumAge else { continue }
            // The journal keeps whole seconds.
            if let lastReported, end.timeIntervalSince(lastReported) < 1 { return nil }
            if waitForPowerLog, !powerLogRead(end: end, in: events) { return nil }
            let asleep = events.first { $0.date == session.start && $0.kind == .sleep }
            let awake = events.first { $0.date == end && ($0.kind == .wake || $0.kind == .lidOpened) }
            return SleepReport(start: session.start, end: end, batteryBefore: asleep?.batteryPercent,
                               batteryAfter: awake?.batteryPercent,
                               onPowerAdapter: asleep?.onPowerAdapter == true && awake?.onPowerAdapter == true,
                               hibernated: session.hibernated, portable: portable,
                               darkWakeSeconds: TimeInterval(awake?.darkWakeSeconds ?? 0))
        }
        return nil
    }

    /// The service read the power log for the wake at `end` (`PowerLogAnnotation` gives it its
    /// dark wakes, about 15 s after the wake), so the sleep before it has the time macOS gave.
    /// A sleep ended by the lid with no wake journaled has nothing to wait for.
    static func powerLogRead(end: Date, in events: [SleepEvent]) -> Bool {
        guard let wake = events.first(where: {
            $0.kind == .wake && $0.date >= end.addingTimeInterval(-1) && $0.date.timeIntervalSince(end) < SleepLog.sameWakeDelay
        }) else { return true }
        return wake.darkWakes != nil
    }

    public static var title: String { String(localized: "While your Mac slept") }

    /// From this length the range names the days, and from `daysFrom` the duration counts days
    /// (Mac mini, 2026-12-17: "147 h 52 min asleep · 9:20-13:12" did not say which days).
    static let datesFrom: TimeInterval = 24 * 3600
    static let daysFrom: TimeInterval = 48 * 3600

    /// "Dec 12 at 9:20 AM", in the person's date and time format.
    public static let dayAndTime = Date.FormatStyle().month(.abbreviated).day().hour().minute()

    /// "23:12-07:31", in the person's time format; from 24 h, "Dec 12 at 9:20 AM - Dec 13 at 3:25 PM".
    public var timeRange: String {
        guard end.timeIntervalSince(start) < Self.datesFrom else {
            return start.formatted(Self.dayAndTime) + " - " + end.formatted(Self.dayAndTime)
        }
        return start.formatted(date: .omitted, time: .shortened) + "-" + end.formatted(date: .omitted, time: .shortened)
    }

    /// "8 h 19 min asleep · 23:12-07:31 · battery 80 % → 78 % (-2 %) · hibernated". A desktop Mac has no battery:
    /// neither the adapter nor the battery is mentioned there. Long dark wakes are not counted as
    /// asleep: "3 h 56 min asleep · 21:24-9:35 · 8 h 15 min awake in the background · …".
    public var body: String {
        let total = end.timeIntervalSince(start)
        let background = darkWakeSeconds >= Self.darkWakeShown ? min(darkWakeSeconds, total) : 0
        var parts = [String(localized: "\(Self.duration(total - background)) asleep"), timeRange]
        if background > 0 {
            parts.append(String(localized: "\(Self.duration(background)) awake in the background"))
        }
        if onPowerAdapter, portable {
            parts.append(batteryAfter.map { String(localized: "on power adapter, battery \($0) %") }
                ?? String(localized: "on power adapter"))
        } else if let before = batteryBefore, let after = batteryAfter {
            // No difference to name when the battery charged meanwhile.
            parts.append(after < before ? String(localized: "battery \(before) % → \(after) % (-\(before - after) %)")
                : String(localized: "battery \(before) % → \(after) %"))
        }
        if hibernated { parts.append(String(localized: "hibernated")) }
        return parts.joined(separator: " · ")
    }

    /// "45 min", "8 h", "8 h 19 min" (rounded to the minute); from 48 h, "6 d 4 h" (rounded to
    /// the hour).
    public static func duration(_ seconds: TimeInterval) -> String {
        if seconds >= daysFrom {
            let hours = Int((seconds / 3600).rounded())
            return hours % 24 == 0 ? String(localized: "\(hours / 24) d")
                : String(localized: "\(hours / 24) d \(hours % 24) h")
        }
        // At least 1 min, as the journal: "Immediately" reports sleeps of a few seconds.
        let minutes = max(1, Int((seconds / 60).rounded()))
        return minutes < 60 ? String(localized: "\(minutes) min")
            : minutes % 60 == 0 ? String(localized: "\(minutes / 60) h")
            : String(localized: "\(minutes / 60) h \(minutes % 60) min")
    }
}
