import Foundation
import SleepStewardShared

/// Top of the menu: a title over grey lines, each after a symbol.
public struct MenuHeader: Equatable, Sendable {
    public struct Line: Equatable, Sendable {
        /// SF Symbol, nil for none.
        public var symbol: String?
        public var text: String

        public init(symbol: String?, text: String) {
            self.symbol = symbol
            self.text = text
        }
    }

    public var title: String
    public var lines: [Line]

    public init(title: String, lines: [Line]) {
        self.title = title
        self.lines = lines
    }
}

extension StatusText {
    /// While the Mac is kept awake (by Sleep Steward or another app), "Sleep prevented for 12 min",
    /// then the session, the agents or apps, the other apps and the lid line (left out when they
    /// override it); otherwise the lid line and hibernation.
    public var menuHeader: MenuHeader {
        let detail = menuDetail.map { MenuHeader.Line(symbol: menuDetailSymbol, text: $0) }
        guard let title = sleepPreventedTitle else {
            return MenuHeader(title: statusLine, lines: [detail].compactMap { $0 })
        }
        let lines: [MenuHeader.Line?] = [
            sessionLine.map { .init(symbol: AwakeReason.session.badgeSymbol, text: $0) },
            awakeLine.map { .init(symbol: awakeLineSymbol, text: $0) },
            blockersLine.map { .init(symbol: AwakeReason.others.badgeSymbol, text: $0) },
            lidLineOverridden ? nil : .init(symbol: statusLineSymbol, text: statusLine),
            sleepMenuLine.map { .init(symbol: "apple.logo", text: $0) },
            detail,
        ]
        return MenuHeader(title: title, lines: lines.compactMap { $0 })
    }

    /// Menu header while Sleep Steward holds sleep off: "Sleep prevented for 1 h 5 min".
    var sleepPreventedTitle: String? {
        // Never the plain lid line while the icon says the Mac is kept awake, even before
        // `awakeSince` caught up (it follows `status` and `serviceState`).
        guard case .awake = iconState else { return nil }
        let since = awakeSince ?? awakeStart
        let minutes = max(1, Int(now.timeIntervalSince(since) / 60))
        switch minutes {
        case ..<60: return String(localized: "Sleep prevented for \(minutes) min")
        case let m where m % 60 == 0: return String(localized: "Sleep prevented for \(m / 60) h")
        case let m: return String(localized: "Sleep prevented for \(m / 60) h \(m % 60) min")
        }
    }

    /// Closing the lid would keep the Mac awake now (a session or AI agents, within the Safety
    /// guards): the "Sleeps when you close the lid" line no longer applies.
    var lidLineOverridden: Bool {
        // A desktop Mac: the idle sleep line no longer applies while anything holds it off.
        if !variant.hasLid {
            return status?.idleSleepPrevented == true || status?.sleepDisabledBySleepSteward == true
                || !sleepBlockers.isEmpty
        }
        return statusIsOK && status?.lidPlan?.action != .stayAwake
            && (status?.sleepDisabledBySleepSteward == true || status?.keepingAwake == true)
            // The Store edition only holds a closed lid with the adapter and a screen.
            && (variant.hasBackgroundService
                || (status?.onPowerAdapter == true && externalDisplay))
    }

    /// Grey menu line saying why the Mac stays awake when AI agents or watched apps hold it:
    /// "Staying awake while Claude Code works". nil otherwise (a session has its own line).
    var awakeLine: String? {
        let names: [String]
        let finishing: Bool
        switch iconState {
        case .awake(.agents):
            let sessions = status?.agents ?? []
            names = Set(sessions.map(\.agent.displayName) + workingAIApps.map(\.name)).sorted()
            finishing = sessions.allSatisfy(\.finishing) && workingAIApps.allSatisfy { $0.state == .finishing }
        case .awake(.app):
            names = workingApps.map(\.name)
            finishing = workingApps.allSatisfy { $0.state == .finishing }
        default:
            return nil
        }
        guard !names.isEmpty else { return nil }
        let list = names.formatted(.list(type: .and))
        switch (names.count > 1, finishing) {
        case (false, false): return String(localized: "Staying awake while \(list) works")
        case (false, true): return String(localized: "Staying awake while \(list) finishes")
        case (true, false): return String(localized: "Staying awake while \(list) work")
        case (true, true): return String(localized: "Staying awake while \(list) finish")
        }
    }

    /// Grey menu line naming the other apps that hold sleep off: "Kept awake by Time Machine
    /// backup and Safari". Shown whatever Sleep Steward does, so the header names every reason.
    var blockersLine: String? {
        guard !sleepBlockers.isEmpty else { return nil }
        let list = sleepBlockers.map { AwakeList.localizedServiceName($0.name) }.formatted(.list(type: .and))
        return String(localized: "Kept awake by \(list)")
    }

    /// Grey line in the menu header while Sleep Steward holds `disablesleep 1`: macOS then greys
    /// out the Sleep item of the Apple menu, so Sleep Now in this menu is the way to sleep. The
    /// header puts the Apple logo before it.
    var sleepMenuLine: String? {
        guard serviceRunning, status?.sleepDisabledBySleepSteward == true else { return nil }
        return String(localized: "> Sleep is greyed out: use Sleep Now", comment: "After the Apple logo, for the Apple menu")
    }

    /// Symbols before the grey lines of the menu header (owner, 2026-12-09): those of the menu bar
    /// badges for what keeps the Mac awake.
    var awakeLineSymbol: String? {
        switch iconState {
        case .awake(.agents): AwakeReason.agents.badgeSymbol
        case .awake(.app): AwakeReason.app.badgeSymbol
        default: nil
        }
    }

    var statusLineSymbol: String? {
        guard serviceState == .running, let status else { return nil }
        if sleepDisabledByOther { return "exclamationmark.triangle.fill" }
        if !variant.hasLid { return "display" }
        return status.lidPlan?.action == .stayAwake ? "list.bullet.rectangle" : "laptopcomputer"
    }

    /// Hibernation: a battery on a portable ("Stops using the battery…"); on a desktop, a shield
    /// for hybrid sleep, a snowflake for delayed hibernation (no hybrid sleep available).
    var menuDetailSymbol: String {
        if variant.hasLid { return "battery.75percent" }
        return HybridSleep.isAvailable(hasLid: variant.hasLid, status: status) ? "bolt.shield" : "snowflake"
    }

    /// Second line of the menu status, nil when there is nothing to add.
    var menuDetail: String? {
        guard serviceRunning, let s = status?.settings else { return nil }
        if !variant.hasLid {
            guard s.enabled else { return nil }
            if HybridSleep.isAvailable(hasLid: variant.hasLid, status: status) {
                // The real mode, not only the switch: another tool may have changed it.
                return HybridSleep.isActive(hasLid: variant.hasLid, status: status)
                    ? String(localized: "Hybrid sleep: survives a power cut") : nil
            }
            switch s.hibernateDelayMinutes {
            case ...0: return nil
            case 60: return String(localized: "Hibernates after 1 hour asleep")
            case let m where m % 60 == 0: return String(localized: "Hibernates after \(m / 60) hours asleep")
            case let m: return String(localized: "Hibernates after \(m) minutes asleep")
            }
        }
        // The plan, not the General lid action: with "Do what macOS does" there, the battery
        // settings or a rule can still sleep and hibernate.
        let plan = status?.lidPlan
        guard plan?.action == .sleep || (plan == nil && s.enabled) else { return nil }
        let battery = usesBatterySettings
        switch plan?.hibernateDelayMinutes ?? s.hibernateDelayMinutes {
        case ..<0: return nil
        case 0:
            return battery ? String(localized: "On battery: stops using the battery right away")
                : String(localized: "Stops using the battery right away")
        case 60:
            return battery ? String(localized: "On battery: stops using the battery after 1 hour asleep")
                : String(localized: "Stops using the battery after 1 hour asleep")
        case let m where m % 60 == 0:
            return battery ? String(localized: "On battery: stops using the battery after \(m / 60) hours asleep")
                : String(localized: "Stops using the battery after \(m / 60) hours asleep")
        case let m:
            return battery ? String(localized: "On battery: stops using the battery after \(m) minutes asleep")
                : String(localized: "Stops using the battery after \(m) minutes asleep")
        }
    }
}
