/// Whether an app bundle found in the Applications folders is one of the known apps
/// (`KnownApps` in `WatchedAppsView.swift`).
public enum KnownAppBundle {
    /// - Parameters:
    ///   - name: the bundle's name without `.app`; `identifier`: its `CFBundleIdentifier`.
    ///   - appName: the beginning of the known app's bundle name (Premiere Pro carries the year).
    ///   - notAppName: a longer bundle name that belongs to another app.
    ///   - identifiers: when not empty, only a bundle with one of these identifiers is the app:
    ///     for a name other apps share (Strata, also Strata Design 3D).
    public static func matches(name: String, identifier: String?, appName: String, notAppName: String?,
                               identifiers: [String]) -> Bool {
        if !identifiers.isEmpty { return identifier.map(identifiers.contains) ?? false }
        return name.hasPrefix(appName) && !(notAppName.map(name.hasPrefix) ?? false)
    }
}
