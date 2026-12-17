import Foundation

/// The power assertions that stop macOS's idle sleep, read from what `IOPMCopyAssertionsByProcess`
/// returns (a list per holding process). One reading for every question the daemon asks:
/// whether another process blocks sleep, which ones, and which apps.
public enum PowerAssertions {
    public struct Blocker: Equatable, Sendable {
        public let holder: Int32
        /// The process the assertion is held for (coreaudiod holds one for each app playing sound).
        public let onBehalfOf: Int32?
        /// Who the assertion counts as: the process it is held for, else its holder.
        public var subject: Int32 { onBehalfOf ?? holder }
    }

    // The values of `kIOPMAssertPreventUserIdleSystemSleep`, `kIOPMAssertionTypePreventSystemSleep`
    // and `kIOPMAssertionTypeNoIdleSleep` (the legacy name, still held by Electron apps).
    private static let blockingTypes: Set<String> = [
        "PreventUserIdleSystemSleep", "PreventSystemSleep", "NoIdleSleepAssertion",
    ]

    /// The assertions that stop idle sleep: of a blocking type and not at level 0.
    public static func blocking(in byProcess: [NSNumber: [[String: Any]]]) -> [Blocker] {
        var result: [Blocker] = []
        for (holder, assertions) in byProcess {
            for assertion in assertions {
                // The "true" type resolves legacy names.
                guard let type = (assertion["AssertionTrueType"] ?? assertion["AssertType"]) as? String,
                      blockingTypes.contains(type),
                      (assertion["AssertLevel"] as? Int ?? 255) != 0 else { continue }
                let onBehalf = (assertion["AssertionOnBehalfOfPID"] as? NSNumber)?.int32Value
                result.append(Blocker(holder: holder.int32Value, onBehalfOf: onBehalf.flatMap { $0 > 0 ? $0 : nil }))
            }
        }
        return result
    }

    /// Another process than `own` (Sleep Steward's own assertions are left out) blocks idle sleep.
    public static func othersPrevent(in byProcess: [NSNumber: [[String: Any]]], except own: Int32) -> Bool {
        blocking(in: byProcess).contains { $0.holder != own }
    }

    /// The processes blocking idle sleep, an assertion held for an app counting as that app's.
    public static func subjects(in byProcess: [NSNumber: [[String: Any]]]) -> Set<Int32> {
        Set(blocking(in: byProcess).map(\.subject))
    }
}
