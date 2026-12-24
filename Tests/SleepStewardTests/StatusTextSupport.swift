import Foundation
@testable import SleepStewardAppCore
import SleepStewardShared

// Fixtures of the tests of the app's sentences (`StatusText`) and settings (`SettingsVisibility`).

extension MacVariant {
    static let fullPortable = MacVariant(hasLid: true, macName: "MacBook", hasBackgroundService: true)
    static let fullDesktop = MacVariant(hasLid: false, macName: "Mac mini", hasBackgroundService: true)
    static let litePortable = MacVariant(hasLid: true, macName: "MacBook", hasBackgroundService: false)
    static let liteDesktop = MacVariant(hasLid: false, macName: "Mac mini", hasBackgroundService: false)
    static let all = [fullPortable, fullDesktop, litePortable, liteDesktop]
}

let videoApp = WatchedApp(name: "HandBrake", bundlePath: "/Applications/HandBrake.app")
let encoder = WatchedApp(name: "ffmpeg", executables: ["ffmpeg"])
let aiApp = WatchedApp(name: "Ollama", executables: ["ollama"])

/// A status at rest: nothing holds sleep off.
func appStatus(_ settings: SleepStewardSettings = SleepStewardSettings(),
               _ change: (inout DaemonStatus) -> Void = { _ in }) -> DaemonStatus {
    var status = DaemonStatus(version: "2.1.1", settings: settings, phase: .idle, pendingWake: nil, lidClosed: false,
                              sleepDisabled: false, hibernateMode: 3, sleepDisabledBySleepSteward: false,
                              keepingAwake: false, onPowerAdapter: true)
    change(&status)
    return status
}

func agent(_ kind: AgentKind, since: Date = t0, finishing: Bool = false) -> AgentSessionInfo {
    AgentSessionInfo(agent: kind, since: since, finishing: finishing, subagents: 0)
}

func activity(_ app: WatchedApp, _ state: WatchedAppActivity.State) -> WatchedAppActivity {
    WatchedAppActivity(id: app.id, name: app.name, state: state)
}

func blocker(_ name: String, since: Date = t0) -> AwakeList.Holder {
    AwakeList.Holder(name: name, appBundlePath: nil, keepsMac: true, keepsScreen: false, since: since, details: [])
}

/// The sentences `minutes` after `t0`.
func text(_ status: DaemonStatus?, on variant: MacVariant = .fullPortable, service: ServiceState = .running,
          externalDisplay: Bool = false, hooks: Bool = false, blockers: [AwakeList.Holder] = [],
          neverSleeps: Bool = false, awakeSince: Date? = nil, minutes: Double = 0) -> StatusText {
    StatusText(variant: variant, serviceState: service, status: status, externalDisplay: externalDisplay,
               agentHooksInstalled: hooks, aiAppNames: ["Ollama"], sleepBlockers: blockers,
               neverSleepsWhenInactive: neverSleeps,
               awakeSince: awakeSince, now: t0 + minutes * 60)
}
