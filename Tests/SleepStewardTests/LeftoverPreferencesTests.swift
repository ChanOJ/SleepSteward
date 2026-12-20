import Foundation
import Testing
@testable import SleepStewardShared

struct LeftoverPreferencesTests {
    @Test func onlyAccountsWithNoProcessLose() {
        let files = [LeftoverPreferences.File(path: "/Users/a/Library/Preferences/x.plist", owner: 501),
                     LeftoverPreferences.File(path: "/Users/b/Library/Preferences/x.plist", owner: 508),
                     LeftoverPreferences.File(path: "/Users/c/Library/Preferences/x.plist", owner: 509)]
        // 501 still runs processes (the uninstalling account, or one logged in): its cfprefsd
        // could write its cached copy back.
        #expect(LeftoverPreferences.removable(files, activeUIDs: [0, 501, 509]) == ["/Users/b/Library/Preferences/x.plist"])
    }

    @Test func findsEachHomesFile() throws {
        let users = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: users) }
        for name in ["a", "b", "Shared"] {
            try FileManager.default.createDirectory(at: users.appendingPathComponent("\(name)/Library/Preferences"),
                                                    withIntermediateDirectories: true)
        }
        try Data("<plist/>".utf8).write(to: users.appendingPathComponent("b/Library/Preferences/io.example.plist"))
        try Data("<plist/>".utf8).write(to: users.appendingPathComponent("Shared/Library/Preferences/io.example.plist"))
        let found = LeftoverPreferences.files(domain: "io.example", usersFolder: users)
        #expect(found == [LeftoverPreferences.File(path: users.path + "/b/Library/Preferences/io.example.plist",
                                                   owner: getuid())])
    }

    @Test func runningProcessesIncludeThisOne() {
        #expect(LeftoverPreferences.activeUIDs().contains(getuid()))
    }
}
