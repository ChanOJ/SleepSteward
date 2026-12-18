/// The Sleep Steward apps the daemon follows: one per account session that runs it (fast user
/// switching). Sleep Steward is active while the set is not empty, and every account with an app
/// in it may control the daemon. No system calls, so that it can be tested; `DaemonService`
/// watches the processes.
public struct AppSessions: Equatable, Sendable {
    /// App process to the user it runs as.
    private var apps: [Int32: UInt32] = [:]
    /// Apps that said they quit (or that the daemon closes): their end is not unexpected.
    private var announced: Set<Int32> = []
    /// While an uninstall closes the other apps: the app that asked, which stays.
    public private(set) var closingExcept: Int32?

    public init() {}

    public struct Connected: Equatable, Sendable {
        public let isNew: Bool
        /// No app ran before this one: Sleep Steward becomes active.
        public let wasEmpty: Bool
    }

    public struct Ended: Equatable, Sendable {
        /// The process was in the set.
        public let wasFollowed: Bool
        /// It was the last one: Sleep Steward becomes inactive.
        public let isLast: Bool
        /// It said it quit (or was closed): not an unexpected quit.
        public let announced: Bool
    }

    public var pids: Set<Int32> { Set(apps.keys) }
    public var users: Set<UInt32> { Set(apps.values) }
    public var isEmpty: Bool { apps.isEmpty }
    public var count: Int { apps.count }

    public func contains(pid: Int32) -> Bool { apps[pid] != nil }

    public mutating func connect(pid: Int32, user: UInt32) -> Connected {
        guard apps[pid] == nil else { return Connected(isNew: false, wasEmpty: false) }
        let wasEmpty = apps.isEmpty
        apps[pid] = user
        announced.remove(pid)
        return Connected(isNew: true, wasEmpty: wasEmpty)
    }

    public mutating func ended(pid: Int32) -> Ended {
        guard apps.removeValue(forKey: pid) != nil else {
            return Ended(wasFollowed: false, isLast: false, announced: false)
        }
        let wasAnnounced = announced.remove(pid) != nil
        return Ended(wasFollowed: true, isLast: apps.isEmpty, announced: wasAnnounced)
    }

    public mutating func announceQuit(pid: Int32) {
        guard apps[pid] != nil else { return }
        announced.insert(pid)
    }

    /// An uninstall from `pid`: every other app is asked to close. Returns them.
    public mutating func startClosing(except pid: Int32) -> [Int32] {
        closingExcept = pid
        let others = apps.keys.filter { $0 != pid }
        announced.formUnion(others)
        return others
    }

    public mutating func finishClosing() {
        closingExcept = nil
    }

    /// Whether a caller may change what the daemon does (reading the status needs nothing more
    /// than the signature): root, the user at the screen, or any user whose app runs (in a
    /// background session too: everything is common to the Mac).
    public func mayControl(caller: UInt32, consoleUser: UInt32?) -> Bool {
        caller == 0 || caller == consoleUser || users.contains(caller)
    }

    /// "Sleep Steward launched" goes in the journal for the first app (not the same process
    /// reconnecting after a daemon restart), and for a new version whatever runs.
    public static func shouldJournalLaunch(wasEmpty: Bool, pid: Int32, journaledPID: Int32?,
                                           version: String?, journaledVersion: String?) -> Bool {
        if let version, let journaledVersion, version != journaledVersion { return true }
        return wasEmpty && pid != journaledPID
    }
}
