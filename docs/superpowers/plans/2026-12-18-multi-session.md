# Several Sessions on One Mac Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The daemon follows every running Sleep Steward app (any account, fast user switching), so that Sleep Steward stays active and agents of background sessions keep the Mac awake; hooks, first run and uninstall behave for a Mac shared by several accounts.

**Architecture:** A tested value type `AppSessions` (Shared) replaces the daemon's single followed app (`appPID`/`appUser`) and `CallerPolicy`'s rule. `DaemonService` keeps one process watcher per app pid and asks `AppSessions` what each connect or exit means. Two optional `DaemonStatus` fields (`appCount`, `closingAppsExcept`) and one XPC method (`closeOtherApps`) carry the uninstall; one optional settings field (`chosenAtFirstRun`) carries the first-run skip. App-side decisions go to `SleepStewardAppCore`, tested.

**Tech Stack:** Swift 5 mode, SwiftPM, Swift Testing, NSXPC, SwiftUI; `scripts/test.sh`, `scripts/localization.py`.

**Spec:** `docs/superpowers/specs/2026-12-18-multi-session-design.md`

## Global Constraints

- Full edition only; ClamStop Lite unchanged (its `StoreDaemonClient` gets the same API surface, doing nothing).
- Run tests with `scripts/test.sh`, never plain `swift test`. After a plain `swift build`, restore `Package.resolved` (`git checkout -- Package.resolved`) before committing.
- Strict TDD for logic; the exception (granted 2026-12-17) covers only few-line changes in the `SleepSteward` executable target, checked by build and reading.
- XPC methods that change anything stay behind `XPCServer.control`. New `DaemonStatus` and settings fields are optional so that an older daemon's reply and older settings files still decode.
- Every UI string ships with de, es, fr, ja, zh-Hans in `Sources/SleepSteward/Localization/<lang>.lproj/Localizable.strings`; `scripts/localization.py` reports nothing. French uses "vous", de/es/zh the informal you. Straight quotes, `-`, `...` except Apple's `…`; non-breaking space before French `:`.
- Repository text in English, inclusive wording ("account", "person", never gendered).
- Reports and logs never name an account other than by uid.

## Review Focus

1. A daemon restart (update takeover) while two apps run: both reconnect through `appStatus`, Sleep Steward ends active, and the journal gets no spurious "quit"; at most one "launched" (accepted).
2. The last app of the set ends while another account's app had announced its quit: "quit" is journaled without "unexpected" only when the last pid announced it.
3. The app at the screen reports `externalDisplay` while a background app reports another value: only the console user's value is applied.
4. Hook removal when the service does not answer (`status == nil`) or the switch's own change is in flight (`requestedKeepAwakeForAgents != nil`): nothing is removed.
5. An uninstall facing an older daemon (no `appCount` in the status): no `closeOtherApps` call is made, the uninstall goes on as today.

---

### Task 1: `AppSessions`, the set of followed apps

**Files:**
- Create: `Sources/SleepStewardShared/AppSessions.swift`
- Test: `Tests/SleepStewardTests/AppSessionsTests.swift`

**Interfaces:**
- Produces:
  - `public struct AppSessions: Equatable, Sendable`, `public init()`
  - `public struct Connected: Equatable { public let isNew: Bool; public let wasEmpty: Bool }`
  - `public mutating func connect(pid: Int32, user: UInt32) -> Connected`
  - `public struct Ended: Equatable { public let wasFollowed: Bool; public let isLast: Bool; public let announced: Bool }`
  - `public mutating func ended(pid: Int32) -> Ended` (unknown pid: `wasFollowed == false`, nothing changes)
  - `public mutating func announceQuit(pid: Int32)` (ignored for an unknown pid)
  - `public mutating func startClosing(except pid: Int32) -> [Int32]` — marks every other pid as announced, sets `closingExcept`, returns the other pids
  - `public mutating func finishClosing()` — `closingExcept = nil`
  - `public private(set) var closingExcept: Int32?`
  - `public var pids: Set<Int32>`, `public var users: Set<UInt32>`, `public var isEmpty: Bool`, `public var count: Int`
  - `public func contains(pid: Int32) -> Bool`
  - `public func mayControl(caller: UInt32, consoleUser: UInt32?) -> Bool`
  - `public static func shouldJournalLaunch(wasEmpty: Bool, pid: Int32, journaledPID: Int32?, version: String?, journaledVersion: String?) -> Bool` — true when (`wasEmpty` and `pid != journaledPID`) or (`version`, `journaledVersion` both non-nil and different)

- [ ] **Step 1: Write the failing tests** in `AppSessionsTests.swift`:
  - `connectReportsNewAndFirst`: empty set, `connect(pid: 10, user: 501)` → `Connected(isNew: true, wasEmpty: true)`; again same pid → `(false, false)`; `connect(pid: 11, user: 502)` → `(true, false)`; `count == 2`, `users == [501, 502]`.
  - `endedTellsLastAndAnnounced`: pids 10 (501) and 11 (502); `announceQuit(pid: 11)`; `ended(pid: 10)` → `Ended(wasFollowed: true, isLast: false, announced: false)`; `ended(pid: 11)` → `(true, true, true)`; `ended(pid: 99)` → `(false, false, false)`; `isEmpty`.
  - `userStaysWhileOneOfItsAppsRuns`: pids 10 and 12 both user 501; `ended(pid: 10)`; `users == [501]`.
  - `mayControlRootConsoleAndFollowedUsers`: set with user 501; `mayControl(caller: 0, consoleUser: nil)`; `(501, nil)`; `(502, 502)`; `!(503, 502)`; empty set: `!(501, nil)`.
  - `closingMarksTheOthersAnnounced`: pids 10, 11, 12; `startClosing(except: 10)` returns `[11, 12]` in any order; `closingExcept == 10`; `ended(pid: 11).announced`; `finishClosing()` → `closingExcept == nil`.
  - `launchJournaledOnFirstAppOrNewVersion`: `shouldJournalLaunch(wasEmpty: true, pid: 5, journaledPID: nil, version: "2.1.0", journaledVersion: "2.1.0")`; `!(wasEmpty: true, pid: 5, journaledPID: 5, same versions)` (daemon restart, same app); `!(wasEmpty: false, pid: 6, journaledPID: 5, same versions)`; `(wasEmpty: false, pid: 6, journaledPID: 5, version: "2.1.1", journaledVersion: "2.1.0")`; `!(wasEmpty: false, version: nil, …)`.

- [ ] **Step 2: Run** `scripts/test.sh --filter AppSessionsTests` — Expected: build failure, `AppSessions` not found.
- [ ] **Step 3: Implement `AppSessions`** (pids to user in a dictionary, an announced-pid set). `CallerPolicy` stays until Task 2.
- [ ] **Step 4: Run** `scripts/test.sh` — Expected: all pass.
- [ ] **Step 5: Commit** `git commit -m "AppSessions: the set of apps the daemon follows"`

### Task 2: Daemon follows every app

**Files:**
- Modify: `Sources/SleepStewardDaemon/main.swift` (`DaemonService`), `Sources/SleepStewardDaemon/XPCServer.swift`, `Sources/SleepStewardShared/CallerPolicy.swift` (remove `CallerPolicy.mayControl`, keep `ClientRequirement`; its rule's doc comment moves to `AppSessions.mayControl`)
- Test: `Tests/SleepStewardTests/DaemonXPCTests.swift`; `Tests/SleepStewardTests/HardeningTests.swift` (its five `CallerPolicy.mayControl` expectations become the same cases on an `AppSessions` holding user 501)

**Interfaces:**
- Consumes: Task 1's `AppSessions`.
- Produces: `DaemonService.sessions: AppSessions` (private(set)); `DaemonService.mayControl(_ caller: UInt32) -> Bool` (signature unchanged); `DaemonService.appConnected(pid:user:)`, `appHeartbeat(pid:)`, `externalDisplayChanged(_:)` unchanged; `appEvent(_ event: AppJournalEvent, pid: pid_t, user: UInt32)` (new `user` parameter).

- [ ] **Step 1: Write the failing test** `aSignedAppOfAnyAccountJoinsTheSet` is not possible without a connection (caller is `UInt32.max`); instead add `refusedCallerReadsNoJournal` if missing, and `appEventFromAnotherAccountIsNotJournaled`: `service.appEvent(AppJournalEvent(kind: .displaysOff …), pid: 1, user: 12345)` with no console user 12345 → `service.sleepLog` unchanged. Expected to fail to compile (no `user:` parameter).
- [ ] **Step 2: Run** `scripts/test.sh --filter DaemonXPCTests` — Expected: compile failure on `appEvent(_:pid:user:)`.
- [ ] **Step 3: Implement** in `DaemonService`:
  - Replace `appWatcher`, `appPID`, `appUser`, `appQuitting` with `sessions` and `watchers: [pid_t: DispatchSourceProcess]`.
  - `mayControl`: `sessions.mayControl(caller:consoleUser: Self.consoleUser())`. This also opens the journal (`getSleepLog`) to every account with an app in the set (owner, 2026-12-18).
  - `appConnected`: `let c = sessions.connect(pid:user:)`; if `!c.isNew` return. Start a watcher; if `kill(pid, 0)` says gone, treat as `appEnded(pid)`. Log "app process P of user U connected, N running". If `shouldJournalLaunch(wasEmpty: c.wasEmpty, pid:, journaledPID: journalState.appPID, version: Self.appVersion(), journaledVersion: journalState.appVersion)` → record `.appLaunched` (detail `SleepLog.updated` when the version changed, as today) and save `journalState`. When `c.wasEmpty` → `controller.setAppRunning(true)`. Then `updateApps()`, `restartIfUpdated()`.
  - `appEnded(pid)` (the watcher's handler): `let e = sessions.ended(pid:)`, cancel and drop its watcher; when `e.isLast`: record `.appQuit` with `e.announced ? nil : SleepLog.unexpected`, `controller.setAppRunning(false)`; else log "app process P ended, N left". `updateApps()`.
  - `appHeartbeat(pid:)`: guard `sessions.contains(pid:)`.
  - `appEvent(_:pid:user:)`: `.appQuit` → `sessions.announceQuit(pid:)`; other kinds only when `user == Self.consoleUser()`.
  - `checkSleepPrevented`: `except: sessions.pids.union([getpid()])`.
  - In `XPCServer.appStatus`: any caller with `pid > 0` joins (`appConnected`, `appHeartbeat`) — the code signature was checked by the connection; `externalDisplayChanged` only when `caller == consoleUser` (expose `DaemonService.isConsoleUser(_:)`). `appEvent` passes `caller`. Update doc comments ("followed app" → "apps in the set").
- [ ] **Step 4: Run** `scripts/test.sh` — Expected: all pass.
- [ ] **Step 5: Commit** `git commit -m "Daemon: follow every running app, of any account"`

### Task 3: Close the other apps before an uninstall

**Files:**
- Modify: `Sources/SleepStewardShared/XPCProtocol.swift`, `Sources/SleepStewardShared/Models.swift` (`DaemonStatus`), `Sources/SleepStewardDaemon/main.swift`, `Sources/SleepStewardDaemon/XPCServer.swift`, `Sources/SleepSteward/DaemonClient.swift`, `Sources/SleepSteward/Store/StoreDaemonClient.swift`, `Sources/SleepSteward/AppModel.swift`, `Sources/SleepSteward/SettingsView.swift`, the five `Localizable.strings`
- Test: `Tests/SleepStewardTests/EncodingTests.swift`

**Interfaces:**
- Consumes: Task 1's `startClosing(except:)`, `finishClosing()`, `closingExcept`, `count`.
- Produces:
  - `DaemonStatus.appCount: Int?`, `DaemonStatus.closingAppsExcept: Int32?` (init parameters with nil defaults)
  - `public func asksToClose(pid: Int32) -> Bool` on `DaemonStatus`: `closingAppsExcept != nil && closingAppsExcept != pid`
  - `public var hasOtherApps: Bool` on `DaemonStatus`: `(appCount ?? 0) > 1`
  - XPC: `func closeOtherApps(reply: @escaping (Data) -> Void)` — replies with the status once the others left, or after 10 s
  - `DaemonClient.closeOtherApps() async throws -> DaemonStatus` (timeout 15 s)
  - `AppModel.closeForUninstallElsewhere()`

- [ ] **Step 1: Write the failing tests** in `EncodingTests.swift`:
  - `statusWithoutAppFieldsDecodes`: a status JSON without `appCount`/`closingAppsExcept` decodes, both nil, `!hasOtherApps`, `!asksToClose(pid: 5)`.
  - `closingAsksEveryOtherApp`: status with `closingAppsExcept: 10`, `appCount: 2` → `asksToClose(pid: 11)`, `!asksToClose(pid: 10)`, `hasOtherApps`.
- [ ] **Step 2: Run** `scripts/test.sh --filter EncodingTests` — Expected: compile failure on the new fields.
- [ ] **Step 3: Implement**
  - `DaemonStatus` fields and helpers; `status()` fills `appCount: sessions.count`, `closingAppsExcept: sessions.closingExcept`.
  - Daemon `closeOtherApps(callerPID:reply:)` via `control`: `let others = sessions.startClosing(except: pid)`; check every 0.5 s on the main queue until none of `others` is in `sessions` or 10 s passed; then `kill(p, SIGTERM)` each remaining one (log it), `finishClosing()`, reply the status. Without others, reply at once.
  - App: `uninstall` — before `restoreDefaults`, when `status?.hasOtherApps == true`, `_ = try? await client.closeOtherApps()`. An older daemon has no `appCount`, so it is never called there.
  - App: after each status answer (`askStatus`), `if answer.asksToClose(pid: getpid()), !uninstalling { closeForUninstallElsewhere() }`. It sets `uninstalling = true`, removes this account's traces exactly as `uninstall` does after the restore (hooks, login item, preferences, Sparkle domain, `removeLibraryLeftovers()`; not the daemon, not the Trash), sends the `appQuit` event, then `NSApp.terminate(nil)`. Factor that part of `uninstall` into `removeAccountTraces()` used by both.
  - `StoreDaemonClient.closeOtherApps()`: returns the current status, no effect.
  - Uninstall confirmation (`SettingsView` `.confirmationDialog`): a message, only when `model.status?.hasOtherApps == true`: "Sleep Steward is also open for another account on this Mac. It will close there too." Translations in the five languages.
- [ ] **Step 4: Run** `scripts/test.sh` and `python3 scripts/localization.py` — Expected: all pass; localization reports nothing.
- [ ] **Step 5: Commit** `git commit -m "Uninstall: close Sleep Steward in the other sessions first"`

### Task 4: Hooks follow the switch when it is off

**Files:**
- Create: `Sources/SleepStewardAppCore/AgentHookSync.swift`
- Modify: `Sources/SleepSteward/AppModel+Settings.swift`
- Test: `Tests/SleepStewardTests/AgentHookSyncTests.swift`

**Interfaces:**
- Produces: `public enum AgentHookSync { case install, remove, none }` with `public static func action(switchOn: Bool?, requested: Bool?, states: [AgentHookSettings.State]) -> AgentHookSync` — `switchOn` is the service's setting, nil when the service did not answer.
  - `.install` when the switch (requested, else service) is on and some state is `.notInstalled`.
  - `.remove` when `switchOn == false`, `requested == nil`, and some state is `.installed` or `.outdated`.
  - `.none` otherwise (always when `switchOn == nil`).

- [ ] **Step 1: Write the failing tests**: `installsMissingWhileOn`, `removesWhileOffWhenAnswered`, `keepsHooksWhenServiceSilent` (`switchOn: nil`, `requested: false`, `[.installed]` → `.none`), `waitsForTheSwitchsOwnChange` (`switchOn: false`, `requested: true`, `[.installed]` → `.none`; `requested: false` → `.none`), `nothingToDo` (`switchOn: false`, `[.notInstalled, .notFound]` → `.none`).
- [ ] **Step 2: Run** `scripts/test.sh --filter AgentHookSyncTests` — Expected: compile failure.
- [ ] **Step 3: Implement** the enum; in `installMissingAgentHooks` use `AgentHookSync.action(switchOn: status?.settings.keepAwakeForAgents, requested: requestedKeepAwakeForAgents, states:)` under the existing guards (`!uninstalling`, `!previewSettings`, `!installingMissingHooks`, `mayChangeAgentHooksAlone`): `.install` → `setAgentHooks(installed: true, automatic: true)` (as today), `.remove` → `setAgentHooks(installed: false, automatic: true)`. Keep the `keepAwakeForAgentsNow` side effect (clearing a settled `requestedKeepAwakeForAgents`) by reading it before.
- [ ] **Step 4: Run** `scripts/test.sh` — Expected: all pass.
- [ ] **Step 5: Commit** `git commit -m "Agent hooks: removed in every account when the switch is off"`

### Task 5: First run in a second account

**Files:**
- Modify: `Sources/SleepStewardShared/Models.swift` (`SleepStewardSettings.chosenAtFirstRun: Bool?`, decoded if present, not clamped), `Sources/SleepStewardAppCore/FirstRunSettings.swift`, `Sources/SleepSteward/WelcomeView.swift`, `Sources/SleepSteward/AppModel.swift` or `AppModel+Settings.swift` (migration), `Sources/SleepSteward/AppDelegate+Development.swift` (`--welcome shared`), `scripts/screenshots.sh` (the shot), the five `Localizable.strings`
- Test: `Tests/SleepStewardTests/FirstRunSettingsTests.swift`, `Tests/SleepStewardTests/EncodingTests.swift`

**Interfaces:**
- Produces:
  - `FirstRunSettings.apply(...)` also sets `settings.chosenAtFirstRun = true`.
  - `public static func asksSettings(_ settings: SleepStewardSettings?) -> Bool` — false only when `settings?.chosenAtFirstRun == true`.
  - `public static func marksChosen(_ settings: SleepStewardSettings, launchedBefore: Bool) -> Bool` — true when `launchedBefore` and `chosenAtFirstRun != true` (an account that ran the welcome before this version).

- [ ] **Step 1: Write the failing tests**: `applyMarksTheSettingsChosen`; `asksOnlyOnAMacWithoutChosenSettings` (nil → true, fresh settings → true, chosen → false); `marksSettingsOfAnEarlierFirstRun` (`launchedBefore: true`, nil → true; already true → false; `launchedBefore: false` → false); `settingsWithoutChosenDecode` in `EncodingTests` (old JSON → nil).
- [ ] **Step 2: Run** `scripts/test.sh --filter FirstRunSettingsTests` — Expected: compile failure.
- [ ] **Step 3: Implement**
  - The field and the two functions. `SleepStewardSettings()` (reset) leaves it nil, so a reset asks again.
  - Migration: on the first status answer, when `marksChosen(status.settings, launchedBefore: <hasLaunchedBefore was set before this launch>)`, `changeSettings { $0.chosenAtFirstRun = true }` once.
  - `WelcomeView`: when `model.serviceRunning` and `!FirstRunSettings.asksSettings(model.status?.settings)`, show one screen instead of the steps: heading "Sleep Steward is already set up on this Mac", detail "Its settings are shared by every account on this Mac. You can change them at any time in Settings.", button "Done" that closes without `pendingFirstRun` (hooks follow the switch through Task 4). The approval step stays as today when the service is not running.
  - Development flag: `--welcome shared` renders that screen (add to `developmentRunFlags` if it is a new flag); `scripts/screenshots.sh` gets a `welcome-shared` shot.
  - Translations in the five languages.
- [ ] **Step 4: Run** `scripts/test.sh`, `python3 scripts/localization.py`, then `scripts/build-app.sh` and `scripts/screenshots.sh --all <scratch folder> --shots "welcome-shared" --lang en --appearance light` (also `fr`, `ja`) — Expected: tests pass, localization clean, the screen reads well in the three languages (no clipping).
- [ ] **Step 5: Commit** `git commit -m "First run: no settings questions when the Mac already has them"`

### Task 6: Docs and test plans

**Files:**
- Modify: `docs/architecture.md` ("XPC and who may call", watchdog, "Sleep journal" access, "First run", "Defaults restored on uninstall"), `docs/updates.md` (other accounts' apps keep the old code until they restart), `docs/user-guide.md` (several accounts; uninstall closes the app in the other sessions), `docs/testing.md` (`CallerPolicy` → `AppSessions`), `docs/test-plans/manual-full.md` (a two-account module with the spec's five owner checks), `docs/test-plans/full.md` (welcome shared screen, uninstall message), `docs/test-plans/README.md` ("Run only what changed" map), `docs/release-notes/2.1.0.md`, `TODO.md`

- [ ] **Step 1:** Write each change; no stale mention of "the followed app" or `CallerPolicy.mayControl` remains (`grep -rn "CallerPolicy.mayControl\|followed app" docs Sources` returns only intended lines).
- [ ] **Step 2: Run** `scripts/test.sh` — Expected: all pass.
- [ ] **Step 3: Commit** `git commit -m "Docs: several sessions on one Mac"`

## Final checks

- `scripts/test.sh` — all pass.
- `python3 scripts/localization.py` — no report.
- `swift build` then `git checkout -- Package.resolved` — builds.
- `git status` — nothing untracked but intended files; `.github/workflows/ci.yml` inclusion list already covers `Sources/` and `Tests/` (no change needed).
