/// Which app bundle found in the Applications folders is one of the known apps
/// (`KnownApps` in `WatchedAppsView.swift`).
public enum KnownAppBundle {
    public struct Found: Equatable, Sendable {
        /// The bundle's name without `.app`, and its `CFBundleIdentifier`.
        public var name: String
        public var identifier: String?
        public init(name: String, identifier: String?) {
            self.name = name
            self.identifier = identifier
        }
    }

    /// The index in `bundles` of the known app, or nil.
    /// - Parameters:
    ///   - appName: the beginning of the app's bundle name (Premiere Pro carries the year).
    ///   - notAppName: a longer bundle name that belongs to another app.
    ///   - identifiers: the app's bundle identifiers; one followed by a version (`.26`, `16`)
    ///     also counts. When not empty, they decide: a name is shared by other apps (Amp and
    ///     Amphetamine, Strata and Strata Design 3D).
    ///   - nameFallback: for identifiers not confirmed on a real app: when no bundle has one,
    ///     the name decides, so a wrong identifier loses nothing.
    public static func find(in bundles: [Found], appName: String, notAppName: String? = nil,
                            identifiers: [String], nameFallback: Bool = false) -> Int? {
        if !identifiers.isEmpty {
            if let index = bundles.firstIndex(where: { bundle in
                bundle.identifier.map { id in identifiers.contains { isVersion(of: $0, id) } } ?? false
            }) { return index }
            if !nameFallback { return nil }
        }
        return bundles.firstIndex { $0.name.hasPrefix(appName) && !(notAppName.map($0.name.hasPrefix) ?? false) }
    }

    private static func isVersion(of known: String, _ identifier: String) -> Bool {
        guard identifier.hasPrefix(known) else { return false }
        var rest = identifier.dropFirst(known.count)
        if rest.first == "." { rest = rest.dropFirst() }
        return rest.allSatisfy(\.isNumber)
    }
}
