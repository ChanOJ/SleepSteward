/// What the menu bar icon shows (spec H1).
public enum MenuBarIconState: Equatable, Sendable {
    /// Sleep Steward works: the lid puts the Mac to sleep.
    case active
    /// The Mac stays awake, with a badge saying why (highest priority first): a Stay Awake
    /// session, AI agents work, a watched app works (video export, encoding; spec C5), or an app
    /// outside Sleep Steward holds sleep off (a backup, a video, `caffeinate`).
    case awake(AwakeReason)
    /// The background service is not working (not running, not allowed, or sleep disabled by
    /// something else): the icon is crossed out. "Do what macOS does" keeps the plain icon.
    case inactive
}

/// Why the Mac stays awake, in order of priority for the menu bar badge.
public enum AwakeReason: CaseIterable, Sendable {
    case session
    case agents
    case app
    /// Another app holds sleep off; Sleep Steward does not (owner's choice of symbol, 2026-12-08).
    case others

    public var badgeSymbol: String {
        switch self {
        case .agents: "sparkles"
        case .session: "cup.and.saucer.fill"
        case .app: "hourglass"
        case .others: "hand.raised.fill"
        }
    }
}
