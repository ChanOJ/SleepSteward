import Foundation

/// Uninstall: an app's preferences file, once its domain was cleared. cfprefsd writes the empty
/// domain back 4 to 10 s later (Mac mini and MacBook, 2026-12-20); a file deleted before that
/// write comes back empty, one deleted after it stays gone.
public enum PreferencesFile {
    /// Waits for the file to hold an empty dictionary (or to be gone), then deletes it. Returns
    /// false if `timeout` passed first; the file is deleted anyway.
    public static func deleteOnceEmptied(path: String, timeout: TimeInterval = 15,
                                         poll: TimeInterval = 0.25) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        var emptied = isEmptied(path)
        while !emptied, Date() < deadline {
            try? await Task.sleep(for: .seconds(poll))
            emptied = isEmptied(path)
        }
        try? FileManager.default.removeItem(atPath: path)
        return emptied
    }

    private static func isEmptied(_ path: String) -> Bool {
        guard let data = FileManager.default.contents(atPath: path) else { return true }
        let plist = try? PropertyListSerialization.propertyList(from: data, format: nil)
        return (plist as? [String: Any])?.isEmpty ?? false
    }
}
