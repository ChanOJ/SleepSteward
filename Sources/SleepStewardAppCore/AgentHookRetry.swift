import Foundation

/// Remembers the agents' settings files the app could not change, so that the automatic check
/// (every 20 s) does not try them again, and raise the error alert again, until the file
/// changes. Asking in the settings window always tries.
public struct AgentHookRetry {
    private var failures: [String: String] = [:]

    public init() {}

    public func shouldTry(_ file: URL) -> Bool {
        failures[file.path] != Self.fingerprint(of: file)
    }

    public mutating func failed(_ file: URL) {
        failures[file.path] = Self.fingerprint(of: file)
    }

    public mutating func succeeded(_ file: URL) {
        failures[file.path] = nil
    }

    /// Modification date and size: what changes when the person fixes the file.
    private static func fingerprint(of file: URL) -> String {
        let real = AgentHookFile.resolved(file)
        let attributes = try? FileManager.default.attributesOfItem(atPath: real.path)
        let date = (attributes?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let size = (attributes?[.size] as? Int) ?? -1
        return "\(date) \(size)"
    }
}
