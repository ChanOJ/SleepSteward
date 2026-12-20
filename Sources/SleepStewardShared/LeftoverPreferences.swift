import Darwin
import Foundation

/// Uninstall: the app's preferences in accounts where it does not run (spec: several accounts).
/// An app that runs clears its own; the daemon (root) deletes the file of an account with no
/// process left, where no cfprefsd holds a cached copy that would write it back.
public enum LeftoverPreferences {
    public struct File: Equatable, Sendable {
        public var path: String
        public var owner: UInt32

        public init(path: String, owner: UInt32) {
            self.path = path
            self.owner = owner
        }
    }

    /// The files of accounts that run no process (logged out).
    public static func removable(_ files: [File], activeUIDs: Set<UInt32>) -> [String] {
        files.filter { !activeUIDs.contains($0.owner) }.map(\.path)
    }

    /// `<home>/Library/Preferences/<domain>.plist` of each folder of `usersFolder`, but Shared.
    public static func files(domain: String, usersFolder: URL = URL(fileURLWithPath: "/Users")) -> [File] {
        let manager = FileManager.default
        let names = (try? manager.contentsOfDirectory(atPath: usersFolder.path)) ?? []
        return names.sorted().compactMap { name in
            guard name != "Shared", !name.hasPrefix(".") else { return nil }
            let path = usersFolder.appendingPathComponent("\(name)/Library/Preferences/\(domain).plist").path
            guard let attributes = try? manager.attributesOfItem(atPath: path),
                  attributes[.type] as? FileAttributeType == .typeRegular,
                  let owner = attributes[.ownerAccountID] as? NSNumber else { return nil }
            return File(path: path, owner: owner.uint32Value)
        }
    }

    /// The users that run at least one process.
    public static func activeUIDs() -> Set<UInt32> {
        var uids = Set<UInt32>()
        for pid in ProcessTable.allPIDs() {
            var info = proc_bsdinfo()
            let size = Int32(MemoryLayout<proc_bsdinfo>.size)
            if proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size { uids.insert(info.pbi_uid) }
        }
        return uids
    }
}
