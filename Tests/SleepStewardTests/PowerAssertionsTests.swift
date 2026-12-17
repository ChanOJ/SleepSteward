@testable import SleepStewardShared
import Foundation
import Testing

/// What `IOPMCopyAssertionsByProcess` returns, written from what `pmset -g assertions` showed on a
/// Mac mini (Intel, macOS 15.8.3, 2026-12-17): the Claude app holds a legacy "NoIdleSleepAssertion"
/// named "Electron", sharingd one "Handoff", WindowServer and bluetoothd only mark the user active.
private func assertion(_ type: String, trueType: String? = nil, level: Int? = 255,
                       onBehalfOf: Int? = nil, name: String = "x") -> [String: Any] {
    var result: [String: Any] = ["AssertType": type, "AssertName": name]
    if let trueType { result["AssertionTrueType"] = trueType }
    if let level { result["AssertLevel"] = level }
    if let onBehalfOf { result["AssertionOnBehalfOfPID"] = NSNumber(value: onBehalfOf) }
    return result
}

private let claude = assertion("NoIdleSleepAssertion", trueType: "PreventUserIdleSystemSleep", name: "Electron")
private let handoff = assertion("PreventUserIdleSystemSleep", name: "Handoff")
private let userIsActive = assertion("UserIsActive", name: "tickle")

private func map(_ entries: [Int32: [[String: Any]]]) -> [NSNumber: [[String: Any]]] {
    Dictionary(uniqueKeysWithValues: entries.map { (NSNumber(value: $0.key), $0.value) })
}

@Suite struct PowerAssertionsTests {
    @Test func aLegacyNameIsResolvedToWhatItBlocks() {
        let blocking = PowerAssertions.blocking(in: map([8926: [claude]]))
        #expect(blocking.map(\.holder) == [8926])
    }

    @Test func theLegacyNameBlocksEvenWithoutItsTrueType() {
        let legacy = assertion("NoIdleSleepAssertion")
        #expect(PowerAssertions.blocking(in: map([1: [legacy]])).map(\.holder) == [1])
    }

    @Test func markingTheUserActiveDoesNotBlock() {
        #expect(PowerAssertions.blocking(in: map([173: [userIsActive]])).isEmpty)
    }

    @Test func anAssertionAtLevelZeroDoesNotBlock() {
        #expect(PowerAssertions.blocking(in: map([1: [assertion("PreventUserIdleSystemSleep", level: 0)]])).isEmpty)
    }

    @Test func aMissingLevelCountsAsOn() {
        #expect(PowerAssertions.blocking(in: map([1: [assertion("PreventSystemSleep", level: nil)]])).count == 1)
    }

    @Test func soundPlayedForAnAppIsHeldOnItsBehalf() {
        let audio = assertion("PreventUserIdleSystemSleep", onBehalfOf: 500, name: "Playing audio")
        let blocking = PowerAssertions.blocking(in: map([77: [audio]]))
        #expect(blocking.map(\.holder) == [77])
        #expect(blocking.map(\.onBehalfOf) == [500])
        #expect(blocking.map(\.subject) == [500])
    }

    @Test func theHolderIsTheSubjectWithoutAnOnBehalfPID() {
        #expect(PowerAssertions.blocking(in: map([441: [handoff]])).map(\.subject) == [441])
    }

    @Test func othersPreventIdleSleepLeavesOutTheGivenProcess() {
        let all = map([441: [handoff], 8926: [claude], 173: [userIsActive]])
        #expect(PowerAssertions.othersPrevent(in: all, except: 99))
        #expect(PowerAssertions.othersPrevent(in: map([4937: [handoff]]), except: 4937) == false)
        #expect(PowerAssertions.othersPrevent(in: map([4937: [handoff], 8926: [claude]]), except: 4937))
    }

    @Test func theProcessesPreventingSleepAreTheSubjects() {
        let audio = assertion("PreventUserIdleSystemSleep", onBehalfOf: 500)
        let all = map([441: [handoff], 77: [audio], 173: [userIsActive]])
        #expect(PowerAssertions.subjects(in: all) == [441, 500])
    }
}
