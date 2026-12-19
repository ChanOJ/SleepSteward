@testable import SleepStewardShared
import Testing

/// The apps the daemon follows, one per account session (fast user switching).
@Suite struct AppSessionsTests {
    @Test func connectReportsNewAndFirst() {
        var sessions = AppSessions()
        #expect(sessions.connect(pid: 10, user: 501) == AppSessions.Connected(isNew: true, wasEmpty: true))
        #expect(sessions.connect(pid: 10, user: 501) == AppSessions.Connected(isNew: false, wasEmpty: false))
        #expect(sessions.connect(pid: 11, user: 502) == AppSessions.Connected(isNew: true, wasEmpty: false))
        #expect(sessions.count == 2)
        #expect(sessions.users == [501, 502])
        #expect(sessions.pids == [10, 11])
    }

    @Test func endedTellsLastAndAnnounced() {
        var sessions = AppSessions()
        _ = sessions.connect(pid: 10, user: 501)
        _ = sessions.connect(pid: 11, user: 502)
        sessions.announceQuit(pid: 11)
        #expect(sessions.ended(pid: 10) == AppSessions.Ended(wasFollowed: true, isLast: false, announced: false))
        #expect(sessions.ended(pid: 11) == AppSessions.Ended(wasFollowed: true, isLast: true, announced: true))
        #expect(sessions.ended(pid: 99) == AppSessions.Ended(wasFollowed: false, isLast: false, announced: false))
        #expect(sessions.isEmpty)
    }

    @Test func quitOfAnUnknownAppIsIgnored() {
        var sessions = AppSessions()
        sessions.announceQuit(pid: 10)
        _ = sessions.connect(pid: 10, user: 501)
        #expect(!sessions.ended(pid: 10).announced)
    }

    @Test func userStaysWhileOneOfItsAppsRuns() {
        var sessions = AppSessions()
        _ = sessions.connect(pid: 10, user: 501)
        _ = sessions.connect(pid: 12, user: 501)
        _ = sessions.ended(pid: 10)
        #expect(sessions.users == [501])
        #expect(sessions.contains(pid: 12))
        #expect(!sessions.contains(pid: 10))
    }

    @Test func mayControlRootConsoleAndFollowedUsers() {
        var sessions = AppSessions()
        #expect(!sessions.mayControl(caller: 501, consoleUser: nil))
        _ = sessions.connect(pid: 10, user: 501)
        #expect(sessions.mayControl(caller: 0, consoleUser: nil))
        #expect(sessions.mayControl(caller: 501, consoleUser: nil))
        #expect(sessions.mayControl(caller: 502, consoleUser: 502))
        #expect(!sessions.mayControl(caller: 503, consoleUser: 502))
    }

    @Test func closingMarksTheOthersAnnounced() {
        var sessions = AppSessions()
        for pid: Int32 in [10, 11, 12] { _ = sessions.connect(pid: pid, user: 500 + UInt32(pid)) }
        #expect(Set(sessions.startClosing(except: 10)) == [11, 12])
        #expect(sessions.closingExcept == 10)
        #expect(sessions.ended(pid: 11).announced)
        sessions.finishClosing()
        #expect(sessions.closingExcept == nil)
    }

    @Test func launchJournaledOnFirstAppOrNewVersion() {
        #expect(AppSessions.shouldJournalLaunch(wasEmpty: true, pid: 5, journaledPID: nil,
                                                version: "2.1.0", journaledVersion: "2.1.0"))
        // The daemon restarted: the same app reconnects.
        #expect(!AppSessions.shouldJournalLaunch(wasEmpty: true, pid: 5, journaledPID: 5,
                                                 version: "2.1.0", journaledVersion: "2.1.0"))
        // Another account's app while one runs.
        #expect(!AppSessions.shouldJournalLaunch(wasEmpty: false, pid: 6, journaledPID: 5,
                                                 version: "2.1.0", journaledVersion: "2.1.0"))
        // Updated while another account's app runs.
        #expect(AppSessions.shouldJournalLaunch(wasEmpty: false, pid: 6, journaledPID: 5,
                                                version: "2.1.1", journaledVersion: "2.1.0"))
        #expect(!AppSessions.shouldJournalLaunch(wasEmpty: false, pid: 6, journaledPID: 5,
                                                 version: nil, journaledVersion: "2.1.0"))
    }
}
