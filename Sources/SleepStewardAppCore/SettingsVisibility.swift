import SleepStewardShared

/// Tabs of the settings window.
public enum SettingsTab: String, CaseIterable, Identifiable, Sendable {
    case general
    case sessions
    case rules
    case safety
    case diagnostics
    case app
    case about

    public var id: String { rawValue }
}

/// The settings of the window, by tab. Updates (`UpdatesSettingsView`) depend on the build and are
/// not here.
public enum Setting: CaseIterable, Sendable {
    // General
    /// "Sleep when inactive": macOS's own delay, shown.
    case sleepWhenInactive
    case lidAction
    /// Desktop Mac the service took over.
    case hybridSleep
    case hibernateDelay
    case separateBattery
    case batteryLidAction
    case batteryHibernateDelay
    case menuBarIcon
    case menuBarIconStyle
    case timeLeft
    case badgeAnimation
    // Stay Awake
    case keepScreensOn
    case agents
    case watchedApps
    // Rules
    case rules
    /// "Hibernate" of a rule that sleeps.
    case ruleHibernateDelay
    // Safety
    case heatGuard
    case onlyWhileCharging
    case longestTime
    case batteryFloor
    case lowBatteryHibernation
    case lowBatteryLevel
    /// "Require password after screen sleep": macOS's own setting, shown; General on a desktop Mac.
    case screenLock
    case lockOnLidClose
    // Diagnostics
    case sleepJournal
    case sleepReport
    // App
    case openAtLogin
    case language
    case sleepShortcut
    /// Also Hibernate Now in the menu.
    case hibernateShortcut
}

/// Which tabs and settings show, and which can be changed, for an edition, a kind of Mac and the
/// service's status. Only settings with real behavior are shown.
public struct SettingsVisibility {
    public var variant: MacVariant
    public var serviceState: ServiceState
    public var status: DaemonStatus?
    /// "Show in the menu bar" is on.
    public var menuBarIconShown: Bool

    public init(variant: MacVariant, serviceState: ServiceState, status: DaemonStatus?, menuBarIconShown: Bool) {
        self.variant = variant
        self.serviceState = serviceState
        self.status = status
        self.menuBarIconShown = menuBarIconShown
    }

    private var settings: SleepStewardSettings { status?.settings ?? SleepStewardSettings() }

    /// On a desktop Mac (no lid), rules choose a lid action and every Safety guard applies with the
    /// lid closed, so neither tab is shown; its screen lock moves to General.
    public var tabs: [SettingsTab] {
        Self.tabs(hasLid: variant.hasLid)
    }

    public static func tabs(hasLid: Bool) -> [SettingsTab] {
        hasLid ? SettingsTab.allCases : SettingsTab.allCases.filter { $0 != .rules && $0 != .safety }
    }

    public func shows(_ setting: Setting) -> Bool { tab(of: setting) != nil }

    /// The tab that shows the setting, nil when it is hidden.
    public func tab(of setting: Setting) -> SettingsTab? {
        let full = variant.hasBackgroundService
        let hasLid = variant.hasLid
        switch setting {
        case .menuBarIcon, .menuBarIconStyle, .timeLeft, .badgeAnimation:
            return .general
        case .sleepWhenInactive:
            return full ? .general : nil
        case .lidAction, .separateBattery:
            return hasLid ? .general : nil
        case .hybridSleep:
            return full && HybridSleep.isAvailable(hasLid: hasLid, status: status) ? .general : nil
        case .hibernateDelay:
            return full && hasLid ? .general : nil
        case .batteryLidAction:
            return hasLid && settings.separateBatterySettings ? .general : nil
        case .batteryHibernateDelay:
            return full && hasLid && settings.separateBatterySettings ? .general : nil
        case .keepScreensOn:
            return .sessions
        case .agents, .watchedApps:
            return full ? .sessions : nil
        case .rules:
            return hasLid ? .rules : nil
        case .ruleHibernateDelay:
            return full && hasLid ? .rules : nil
        case .heatGuard, .longestTime:
            return hasLid ? .safety : nil
        // Always so in the Mac App Store edition: a closed lid cannot be held on battery.
        case .onlyWhileCharging, .batteryFloor, .lowBatteryHibernation, .lowBatteryLevel, .lockOnLidClose:
            return full && hasLid ? .safety : nil
        case .screenLock:
            return full ? (hasLid ? .safety : .general) : nil
        case .sleepJournal, .sleepReport:
            return .diagnostics
        case .openAtLogin, .language, .sleepShortcut:
            return .app
        // Hybrid sleep already saves the memory at each sleep: no Hibernate Now (spec).
        case .hibernateShortcut:
            return full && !HybridSleep.isChosen(hasLid: hasLid, status: status) ? .app : nil
        }
    }

    /// The setting is shown and can be changed.
    public func isEnabled(_ setting: Setting) -> Bool {
        guard shows(setting) else { return false }
        let running = serviceState == .running
        switch setting {
        case .menuBarIcon, .sleepWhenInactive, .screenLock, .lockOnLidClose, .sleepReport, .openAtLogin, .language,
             .sleepShortcut, .hibernateShortcut:
            return true
        case .menuBarIconStyle, .timeLeft, .badgeAnimation:
            return menuBarIconShown
        // Without separate battery settings, General's delay serves both power sources.
        case .hibernateDelay:
            return running && (settings.enabled
                || stayAwakeRuleUsesDelay(notOnlyOn: settings.separateBatterySettings ? .battery : nil))
        case .batteryHibernateDelay:
            return running && (settings.battery.enabled || stayAwakeRuleUsesDelay(notOnlyOn: .adapter))
        case .lowBatteryLevel:
            return running && settings.lowBatteryHibernation
        case .lidAction, .hybridSleep, .separateBattery, .batteryLidAction, .keepScreensOn, .agents, .watchedApps,
             .rules, .ruleHibernateDelay, .heatGuard, .onlyWhileCharging, .longestTime, .batteryFloor,
             .lowBatteryHibernation, .sleepJournal:
            return running
        }
    }

    /// A "Stay awake" rule has no delay of its own: when it ends, the Mac hibernates after the
    /// delay of the power source (`lidPlan`), also under "Do what macOS does".
    private func stayAwakeRuleUsesDelay(notOnlyOn other: Rule.Power?) -> Bool {
        settings.rules.contains { rule in
            rule.enabled && rule.action == .stayAwake && (other == nil || rule.power != other)
        }
    }

    /// "Do what macOS does" is chosen somewhere (General, battery or a rule): the Safety guards
    /// then end staying awake and macOS decides whether the Mac sleeps.
    public var guardsLeaveSleepToMacOS: Bool {
        !settings.enabled || (settings.separateBatterySettings && !settings.battery.enabled)
            || settings.rules.contains { $0.enabled && $0.action == .macOS }
    }

    /// Mac App Store edition: a closed Mac stays awake only with the power adapter and an external
    /// screen, so a "Stay awake" rule takes both conditions and they cannot be changed.
    public func locksPowerAndScreen(for action: Rule.Action) -> Bool {
        !variant.hasBackgroundService && action == .stayAwake
    }
}
