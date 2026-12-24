import Foundation
import SleepStewardShared

/// The plain-words sentences of the menu, the menu bar icon and the settings window, from explicit
/// values so that they can be tested: this file has the status, the icon and the session,
/// `MenuHeader.swift` the menu header, `GeneralSummary.swift` the sentence of the General tab.
/// `String(localized:)` reads the tables of the main bundle, the app's.
public struct StatusText {
    public var variant: MacVariant
    public var serviceState: ServiceState
    /// The service's last status, nil before the first one.
    public var status: DaemonStatus?
    /// A screen other than the built-in one is connected (read in the Mac App Store edition only).
    public var externalDisplay: Bool
    /// At least one AI agent has the hook.
    public var agentHooksInstalled: Bool
    /// Names of the watched apps that count as AI agents.
    public var aiAppNames: Set<String>
    /// Apps and services outside Sleep Steward that keep the Mac awake.
    public var sleepBlockers: [AwakeList.Holder]
    /// macOS is set not to sleep on its own (`SystemSleepState.neverSleepsWhenInactive`).
    public var neverSleepsWhenInactive: Bool
    /// Since when the app has seen the Mac kept awake, nil when it has not noted it (yet).
    public var awakeSince: Date?
    public var now: Date

    public init(variant: MacVariant, serviceState: ServiceState, status: DaemonStatus?, externalDisplay: Bool,
                agentHooksInstalled: Bool, aiAppNames: Set<String>, sleepBlockers: [AwakeList.Holder],
                neverSleepsWhenInactive: Bool, awakeSince: Date?, now: Date) {
        self.variant = variant
        self.serviceState = serviceState
        self.status = status
        self.externalDisplay = externalDisplay
        self.agentHooksInstalled = agentHooksInstalled
        self.aiAppNames = aiAppNames
        self.sleepBlockers = sleepBlockers
        self.neverSleepsWhenInactive = neverSleepsWhenInactive
        self.awakeSince = awakeSince
        self.now = now
    }

    var serviceRunning: Bool { serviceState == .running }

    /// Another app or a command set `pmset disablesleep`: macOS refuses every sleep, so Sleep Now
    /// and Hibernate Now are dimmed in the menu and their shortcuts do nothing.
    public var sleepDisabledByOther: Bool {
        guard let status else { return false }
        return status.sleepDisabled && status.sleepDisabledBySleepSteward != true
    }

    /// Sleep Now and Hibernate Now can work.
    public var canSleepNow: Bool { serviceRunning && !sleepDisabledByOther }

    /// One-line status for the menu and the settings window.
    public var statusLine: String {
        switch serviceState {
        case .checking:
            return String(localized: "Checking…")
        case .requiresApproval:
            return String(localized: "Waiting for approval in System Settings")
        case .notRegistered:
            return String(localized: "Background service not installed")
        case .notFound:
            return String(localized: "Background service missing: run Sleep Steward from the Applications folder")
        case .notResponding:
            return String(localized: "Background service not responding")
        case .running:
            guard let status else { return String(localized: "Checking…") }
            if sleepDisabledByOther {
                return String(localized: "Sleep is disabled on this Mac (pmset disablesleep)")
            }
            // No lid: macOS sleeps a desktop when its screen turns off (Lock Screen settings), unless
            // agents, apps or sessions hold it off.
            if !variant.hasLid {
                return neverSleepsWhenInactive ? String(localized: "Does not sleep on its own")
                    : String(localized: "Sleeps when its screen turns off")
            }
            switch status.lidPlan?.action {
            case .stayAwake: return String(localized: "Rule: stays awake when you close the lid")
            case .macOS:
                return macOSDecidesForNow ? String(localized: "macOS decides when you close the lid, for now")
                    : String(localized: "macOS decides when you close the lid")
            case .sleep, nil: return String(localized: "Sleeps when you close the lid")
            }
        }
    }

    /// A rule, or settings that differ on battery, make "macOS decides" temporary; General's own
    /// "Do what macOS does" lasts.
    private var macOSDecidesForNow: Bool {
        guard let status else { return false }
        return status.lidPlan?.rule != nil
            || (status.settings.separateBatterySettings && status.settings.enabled != status.settings.battery.enabled)
    }

    var statusIsOK: Bool {
        serviceState == .running
            && (status?.sleepDisabled == false || status?.sleepDisabledBySleepSteward == true)
    }

    /// Menu bar icon state (spec H1).
    public var iconState: MenuBarIconState {
        // Crossed out for problems only: "Do what macOS does" is a choice and keeps the plain icon.
        guard serviceState == .running, let status,
              status.sleepDisabled == false || status.sleepDisabledBySleepSteward == true else { return .inactive }
        // Sleep Steward holds sleep off because of the work: lid closed (keepingAwake, disablesleep) or
        // lid open (idle-sleep assertion, outside a session).
        let holding = status.keepingAwake == true || status.sleepDisabledBySleepSteward == true
            || (status.idleSleepPrevented == true && status.session == nil)
        // AI apps without a hook (Ollama, LM Studio…) come with "Stay awake while AI agents work":
        // sparkles too; the hourglass is for the apps added by hand (owner, 2026-12-09).
        let agentsHolding = (!(status.agents ?? []).isEmpty || !workingAIApps.isEmpty)
            && status.settings.keepAwakeForAgents && holding
        // Same precedence as the menu lines: a Stay Awake session first, then AI agents, then apps.
        if status.session != nil { return .awake(.session) }
        if agentsHolding { return .awake(.agents) }
        if !workingApps.isEmpty, holding {
            return .awake(.app)
        }
        if !sleepBlockers.isEmpty { return .awake(.others) }
        return .active
    }

    /// Quitting ends what Sleep Steward keeps awake (session, AI agents, watched apps): ask first
    /// only then (owner, 2026-12-24). Other apps keep the Mac awake without it.
    public var asksBeforeQuitting: Bool {
        switch iconState {
        case .awake(.session), .awake(.agents), .awake(.app): true
        case .awake(.others), .active, .inactive: false
        }
    }

    /// The session's, the first agent's or the oldest other app's start when known, else now.
    public var awakeStart: Date {
        var known = [status?.session?.started] + (status?.agents ?? []).map { Optional($0.since) }
        if case .awake(.others) = iconState { known += sleepBlockers.map { Optional($0.since) } }
        return known.compactMap { $0 }.min() ?? now
    }

    /// Watched apps that hold the Mac awake.
    var workingApps: [WatchedAppActivity] {
        (status?.apps ?? []).filter { $0.holdsTheMac && !isAIApp($0) }
    }
    var workingAIApps: [WatchedAppActivity] {
        (status?.apps ?? []).filter { $0.holdsTheMac && isAIApp($0) }
    }
    func isAIApp(_ activity: WatchedAppActivity) -> Bool {
        status?.settings.watchedApps.contains { $0.id == activity.id && aiAppNames.contains($0.name) } ?? false
    }

    /// The separate battery settings apply now, not those for the power adapter.
    var usesBatterySettings: Bool {
        status?.settings.separateBatterySettings == true && status?.onPowerAdapter == false
            && status?.lidPlan?.rule == nil
    }

    /// Short time left next to the icon: "25m", "1h 20m" (nil without an end time).
    public var sessionTimeLeft: String? {
        guard serviceRunning, let until = status?.session?.until else { return nil }
        let minutes = max(1, Int((until.timeIntervalSince(now) / 60).rounded(.up)))
        if minutes < 60 { return String(localized: "\(minutes)m", comment: "Time left in the menu bar") }
        if minutes % 60 == 0 { return String(localized: "\(minutes / 60)h", comment: "Time left in the menu bar") }
        return String(localized: "\(minutes / 60)h \(minutes % 60)m", comment: "Time left in the menu bar")
    }

    /// "Staying awake until 15:30 (25 min left)" or "Staying awake until you turn it off".
    public var sessionLine: String? {
        guard serviceRunning, let session = status?.session else { return nil }
        guard let until = session.until else { return String(localized: "Staying awake until you turn it off") }
        let time = until.formatted(date: .omitted, time: .shortened)
        let minutes = max(1, Int((until.timeIntervalSince(now) / 60).rounded(.up)))
        let left: String
        switch minutes {
        case ..<60: left = String(localized: "\(minutes) min left")
        case let m where m % 60 == 0: left = String(localized: "\(m / 60) h left")
        case let m: left = String(localized: "\(m / 60) h \(m % 60) min left")
        }
        return String(localized: "Staying awake until \(time) (\(left))")
    }
}
