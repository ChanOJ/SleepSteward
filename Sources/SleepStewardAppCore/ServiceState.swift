/// State of the background service as seen by the app.
public enum ServiceState: Equatable, Sendable {
    case checking
    /// Registered and answering over XPC.
    case running
    /// Registered, waiting for approval in System Settings > General > Login Items.
    case requiresApproval
    case notRegistered
    /// The daemon plist is missing: the app does not run from a complete SleepSteward.app bundle.
    case notFound
    /// Registered and approved but not answering.
    case notResponding
}
