/// The edition and the kind of Mac, which decide what the app says and shows: Sleep Steward or
/// Sleep Steward Lite, on a portable or a desktop.
public struct MacVariant: Equatable, Sendable {
    /// A portable; a desktop Mac has no lid.
    public var hasLid: Bool
    /// The Mac's family name ("Mac mini").
    public var macName: String
    /// The full edition; the Mac App Store edition has no background service.
    public var hasBackgroundService: Bool

    public init(hasLid: Bool, macName: String, hasBackgroundService: Bool) {
        self.hasLid = hasLid
        self.macName = macName
        self.hasBackgroundService = hasBackgroundService
    }
}
