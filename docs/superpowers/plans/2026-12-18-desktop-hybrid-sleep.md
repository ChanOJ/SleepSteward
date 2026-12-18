# Hybrid Sleep on Desktop Macs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** On a desktop Mac, a "Hybrid sleep" switch (on by default) sets `hibernatemode` 25 (on) or 0 (off), delayed hibernation goes away there, and uninstall restores the original mode.

**Architecture:** The daemon's `PowerController` records the desktop's original mode once (new `PersistedState` field), sets the mode the setting implies (on a desktop `hibernateDelayMinutes == never` means off, any other value is stored as 0 and means on), and puts the original back in `restoreDefaults`. `DaemonStatus` carries the original so the app knows hybrid sleep is available. The app replaces the desktop's "Hibernate" picker with a "Hybrid sleep" switch, drops the desktop welcome's hibernation step, and adapts the summary, menu header, Hibernate Now and diagnostics.

**Tech Stack:** Swift 6, SwiftPM, SwiftUI/AppKit, swift-testing (`scripts/test.sh`), `scripts/localization.py`.

**Spec:** `docs/superpowers/specs/2026-12-18-desktop-hybrid-sleep-design.md`

## Global Constraints

- Desktop = `!effects.hasLid` (daemon) / `!Mac.hasLid` (app). Portables: no behavior change.
- Modes: hybrid sleep on = `HibernateMode.hibernate` (25); off = 0. No delayed hibernation on a desktop once the original is recorded.
- Full edition only: UI changes behind `Edition.current.hasBackgroundService`.
- Never call hybrid sleep "hibernation" in UI text. English "Hybrid sleep"; French "Veille hybride".
- Every new or changed string in de, es, fr, ja, zh-Hans in the same task (`scripts/localization.py` reports nothing). French "vous"; de/es/zh informal "you". Public text: keyboard characters only (`"`, `'`, `-`, `...`), inclusive wording.
- `SleepStewardShared` changes change the daemon; app-only logic goes in `SleepStewardAppCore`.
- Tests: `scripts/test.sh` (never plain `swift test`). TDD strict; few-line changes in the `SleepSteward` executable target are the AGENTS.md exception.
- Never fight another tool: the expected mode is set only at takeover and when settings change, never on a wake.

## Review Focus

1. `hibernatemode` unreadable at takeover (Apple silicon Mac mini without the setting): nothing recorded, nothing set, the 2.0.x desktop settings and delayed hibernation stay, retried at the next start. Test in Task 2.
2. Update from 2.0.x on a desktop: delay 60 and mode 0 -> on (delay 0, mode 25, original 0); `never` and mode 0 -> off, mode 0; `never` and mode 25 -> on. Tests in Task 2.
3. Hibernate Now on a desktop with hybrid sleep off: the temporary 25 is put back to 0 at wake. Test in Task 2.
4. Uninstall when `setHibernateMode(original)` fails: `restoreDefaults` returns false and the original stays recorded. Test in Task 2.
5. A desktop set to 0 by another tool while hybrid sleep is on: no wake sets 25 again; diagnostics warn; the menu header does not claim hybrid sleep. Tests in Tasks 2, 3 and 4.

---

### Task 1: Shared model: original mode, expected mode, status field

**Files:**
- Modify: `Sources/SleepStewardShared/Models.swift`
- Test: `Tests/SleepStewardTests/SettingsModelTests.swift`, `Tests/SleepStewardTests/EncodingTests.swift`

**Interfaces:**
- Produces:
  - `PersistedState.desktopOriginalHibernateMode: Int?` (init parameter defaulted to nil; decodes from files without the key). Doc: "`hibernatemode` found when Sleep Steward took over a desktop Mac, put back on uninstall; nil on portables or before takeover."
  - `HibernateMode.desktopMode(delayMinutes: Int) -> Int`: `delayMinutes == SleepStewardSettings.never ? 0 : HibernateMode.hibernate`.
  - `HibernateMode.hybridSleepDelay(_ delayMinutes: Int) -> Int`: `never` stays `never`, any other value becomes 0 (how a desktop stores the switch).
  - `DaemonStatus.desktopOriginalHibernateMode: Int?` (optional, nil from older daemons).

- [ ] **Step 1: Write failing tests**
  - `desktopModeIsZeroOnlyForSleepOnly`: `desktopMode(delayMinutes: never) == 0`; for `[0, 5, 60, 240]` it is 25. `hybridSleepDelay(60) == 0`, `hybridSleepDelay(0) == 0`, `hybridSleepDelay(never) == never`.
  - `persistedStateWithoutDesktopOriginalDecodes`: JSON of the current format without the key decodes with nil; a round trip with 3 keeps 3.
  - `statusWithoutDesktopOriginalDecodes`: a `DaemonStatus` JSON without the key decodes with nil.
- [ ] **Step 2:** `scripts/test.sh` - expected: the tests fail to compile.
- [ ] **Step 3:** Add the members above.
- [ ] **Step 4:** `scripts/test.sh` - expected: all pass.
- [ ] **Step 5:** Commit "Shared: desktop original hibernatemode and hybrid sleep mode".

### Task 2: Daemon: takeover, settings, uninstall, journal

**Files:**
- Modify: `Sources/SleepStewardShared/PowerController.swift`, `Sources/SleepStewardDaemon/main.swift`
- Test: `Tests/SleepStewardTests/DesktopHibernationTests.swift`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `PowerController.adoptDesktopHibernateMode() -> SleepStewardSettings?` (public): on a desktop with no original recorded, reads the mode (twice, as `hibernate()` does); unreadable -> logs, returns nil, changes nothing. Records the original in `state` and saves. Hybrid sleep is on unless the delay is `never` and the mode is not 25. On: delay stored as 0 (returns the new settings when it changed), mode set to 25 when it is not. Off: mode set to 0 when it is not, returns nil. On a portable or with an original already recorded: returns nil, does nothing.
  - `main.swift`: after `controller.start()`, call it; when it returns settings, save them as `apply(_:)` does (store, log). `apply(_:)` saves `controller.settings` after `controller.apply(settings:)` (the controller may normalize the delay). `status()` fills `desktopOriginalHibernateMode` from `controller.state`.

- [ ] **Step 1: Write failing tests** (desktop helper sets `effects.hasLid = false`; reuse `desktop(delayMinutes:)`):
  - `freshInstallTurnsHybridSleepOn`: mode 0, default delay (60) -> mode 25, original 0, returned settings delay 0, `controller.settings.hibernateDelayMinutes == 0`.
  - `neverKeepsSleepOnly`: mode 3, delay `never` -> mode 0, original 3, returns nil.
  - `neverAt25TurnsHybridSleepOn`: mode 25, delay `never` -> mode 25, returned delay 0.
  - `takeoverRunsOnce`: second call after the mode was changed by hand -> nothing set, original unchanged.
  - `takeoverWithUnreadableModeChangesNothing`: `hibernateModeReadFails = true` -> nil, no original, mode untouched; a later call with reads working records it.
  - `portableNeverAdopts`: `hasLid = true` -> nil, no original, mode 3 untouched.
  - `switchingHybridSleepSetsTheMode`: after adoption, `apply(settings:)` with `never` -> mode 0; then 0 -> mode 25; a delay of 60 is stored as 0 (`controller.settings.hibernateDelayMinutes == 0`) and gives 25. Nothing set on a portable or before adoption.
  - `masterSwitchKeepsTheMode`: hybrid on, `apply` with `enabled: false` -> mode stays 25.
  - `noHibernationWakeOnAnAdoptedDesktop`: hybrid off, mode 0, `systemWillSleep()` -> `scheduled` empty.
  - `aWakeNeverSetsTheExpectedMode`: hybrid on, `effects.hibernateMode = 0` ("another tool"), `systemWillSleep()` + `systemDidWake()` -> mode still 0.
  - `hibernateNowRestoresZero`: hybrid off, mode 0, `hibernateNow()` then wake -> mode 0.
  - `restoreDefaultsPutsBackTheOriginal`: original 3, hybrid on (mode 25) -> `restoreDefaults()` true, mode 3, original nil.
  - `restoreDefaultsKeepsTheOriginalWhenRefused`: `setModeFails = true` -> false, original still 3.
  - Replace `aSleepInHibernateMode25IsJournaledAsAHibernation` by `aHybridSleepIsJournaledAsASleep` (desktop, `publishedMode = 25` -> kinds `[.sleep]`) and `aPortableIn25IsJournaledAsAHibernation` (`hasLid = true` -> `[.hibernate, .sleep]`).
  - The existing delayed-hibernation tests of this file run without adoption: they keep passing as the fallback of Review Focus 1.
- [ ] **Step 2:** `scripts/test.sh` - expected: new tests fail.
- [ ] **Step 3:** Implement in `PowerController`:
  - `adoptDesktopHibernateMode()` as above.
  - `apply(settings:)`: on a desktop with an original recorded, store `hybridSleepDelay(_:)` of the delay; after the existing restore, if the current mode differs from `desktopMode(delayMinutes:)`, set it (log "hybrid sleep on/off: hibernatemode N").
  - `desktopHibernationDelay`: nil when an original is recorded.
  - `restoreDefaults()`: after `restoreHibernateMode()`, if an original is recorded, set it when the current mode differs; clear it on success; `complete` also requires it nil.
  - `systemWillSleep()`: record `.hibernate` for a published 25 only when `effects.hasLid`; comment: on a desktop mode 25 is hybrid sleep, journaled as a sleep.
  - Wire `main.swift` as above.
- [ ] **Step 4:** `scripts/test.sh` - expected: all pass.
- [ ] **Step 5:** Commit "Daemon: hybrid sleep on desktop Macs, original mode restored on uninstall".

### Task 3: Diagnostics

**Files:**
- Modify: `Sources/SleepStewardAppCore/HealthCheck.swift`, `Sources/SleepStewardAppCore/DiagnosticsReport.swift`, `Sources/SleepSteward/DiagnosticsTab.swift`, `Sources/SleepSteward/Localization/*.lproj`
- Test: `Tests/SleepStewardTests/DiagnosticsTests.swift`

**Interfaces:**
- Consumes: `DaemonStatus.desktopOriginalHibernateMode`, `HibernateMode.desktopMode(delayMinutes:)`.
- Produces: `HealthFacts.expectedHibernateMode: Int?` (computed: desktop with an original recorded -> `desktopMode(delayMinutes: status.settings.hibernateDelayMinutes)`, else nil).

- [ ] **Step 1: Write failing tests**
  - `desktopModeOtherThanExpectedWarns`: desktop facts (`portable: false`), status idle, original 0, delay 0, mode 0 -> `.hibernateMode` is `.warning`; mode 25 -> `.ok`.
  - `desktopWarnsOnlyAtRest`: same mismatch with phase `.hibernating` -> `.ok`.
  - `desktopBeforeTakeoverKeepsTheOldRule`: original nil, mode 25 -> `.ok`.
  - Existing portable tests unchanged.
  - `reportNamesExpectedAndOriginalModes`: head line `hibernatemode: 0 (expected 25, original 3)` for a desktop with both known; unchanged otherwise.
- [ ] **Step 2:** `scripts/test.sh` - expected: fail.
- [ ] **Step 3:** Implement the rule in `HealthCheck` (desktop with an expected mode: warning when idle and the mode differs; otherwise the current rule) and the report line.
- [ ] **Step 4:** `DiagnosticsTab`, when `expectedHibernateMode` is set: title "The hibernation mode was changed by another app or tool"; explanation "Sleep Steward set \"hibernatemode\" to \(mode) for hybrid sleep, as chosen in General. To set it again, turn Hybrid sleep off and on, or run in Terminal: \(command)"; `hibernateCommand` uses the expected mode. Translations.
- [ ] **Step 5:** `scripts/test.sh` and `python3 scripts/localization.py` - expected: pass, nothing reported.
- [ ] **Step 6:** Commit "Diagnostics: expected hibernatemode on desktop Macs".

### Task 4: Settings, summary, menu, Hibernate Now

**Files:**
- Create: `Sources/SleepStewardAppCore/HybridSleep.swift`
- Modify: `Sources/SleepSteward/SettingsView.swift`, `Sources/SleepSteward/AppModel+Text.swift`, `Sources/SleepSteward/StatusMenu.swift`, `Sources/SleepSteward/GlobalHotKeys.swift` (or its caller), `Sources/SleepSteward/Localization/*.lproj`
- Test: `Tests/SleepStewardTests/HybridSleepTests.swift`

**Interfaces:**
- Consumes: Tasks 1-2.
- Produces (AppCore, `public enum HybridSleep`):
  - `static func isAvailable(hasLid: Bool, status: DaemonStatus?) -> Bool`: `!hasLid && status?.desktopOriginalHibernateMode != nil`.
  - `static func isChosen(hasLid: Bool, status: DaemonStatus?) -> Bool`: available and the delay is not `never`.
  - `static func isActive(hasLid: Bool, status: DaemonStatus?) -> Bool`: chosen and `status.hibernateMode == HibernateMode.hibernate`.
  - `static func settingsDelay(on: Bool) -> Int`: `on ? 0 : SleepStewardSettings.never`.

- [ ] **Step 1: Write failing tests**: portable never available; desktop without original not available; chosen false for `never`, true for 0; active needs mode 25 (chosen with mode 0 -> false); `settingsDelay(on: true) == 0`, `settingsDelay(on: false) == never`.
- [ ] **Step 2:** `scripts/test.sh` - expected: fail.
- [ ] **Step 3:** Implement `HybridSleep`.
- [ ] **Step 4:** UI (executable target, few-line changes):
  - Settings > General, desktop with hybrid available: a `ToggleRow` "Hybrid sleep" with `recommended: true` (the existing "Recommended" tag, owner's request 2026-12-18) bound to `isChosen`, set through `model.setDelay(minutes: HybridSleep.settingsDelay(on:))`, note "Your \(Mac.name) also saves its memory to disk as it goes to sleep, so your work survives a power cut.", disabled while the service does not run. Otherwise (portable, or desktop without an original) the Hibernate picker stays as today.
  - `model.summary` on a desktop with hybrid available: chosen -> "Your \(Mac.name) sleeps when its screen turns off. With hybrid sleep, it also saves its memory to disk, so your work survives a power cut. While AI agents or your chosen apps work, it stays awake."; off -> the same without the middle sentence.
  - `menuDetail` on a desktop: `isActive` -> "Hybrid sleep: survives a power cut"; available but not active -> nil; without hybrid: as today.
  - Hibernate Now menu item and ⇧⌃⌘S not added when `isChosen`; the shortcuts note then reads "⌃⌘S: Sleep Now. In every app." Hot keys re-registered when the setting changes.
- [ ] **Step 5:** Translations; `scripts/test.sh`, `python3 scripts/localization.py` - expected: pass.
- [ ] **Step 6:** Development run `--desktop --snapshot` with `--dump-accessibility` (`docs/dev-workflow.md`): switch and note, summary, menu header, no Hibernate Now with hybrid on. Note in the report if the `--desktop` preview has no way to show "hybrid available" (preview status needs `desktopOriginalHibernateMode` set: add it to the desktop preview in `AppModel+Preview.swift`).
- [ ] **Step 7:** Commit "Settings and menu: hybrid sleep switch on desktop Macs".

### Task 5: Welcome

**Files:**
- Modify: `Sources/SleepSteward/WelcomeView.swift`, `Sources/SleepSteward/AppModel.swift` (step count and `firstRunSkipsApproval` paths, `applyPendingFirstRun`), `scripts/screenshots.sh` (drop `welcome-3-desktop`), `Sources/SleepSteward/Localization/*.lproj` (remove strings only the desktop step used)
- Test: `Tests/SleepStewardTests/FirstRunSettingsTests.swift`

**Interfaces:**
- Consumes: nothing new.
- Produces: `FirstRunResult.hibernateDelayMinutes: Int?`, nil on a desktop; settings built from a result with nil keep their delay (the daemon's takeover choice).

- [ ] **Step 1: Write failing test** `desktopFirstRunKeepsTheDaemonsChoice`: settings with delay 0 plus a result with `hibernateDelayMinutes: nil` -> delay still 0; a portable result with 60 -> 60 (current behavior).
- [ ] **Step 2:** `scripts/test.sh` - expected: fail.
- [ ] **Step 3:** Implement: on a desktop the welcome ends after the approval step ("Step 2 of 2", or "Step 1 of 1" when already allowed; the last step's button reads "Done"); `finish()` sends nil there. Remove `desktopHibernationStep` and its strings.
- [ ] **Step 4:** `scripts/test.sh`, `python3 scripts/localization.py` - expected: pass, no unused keys.
- [ ] **Step 5:** Development runs `--desktop --welcome 1` and `--welcome 2` with `--snapshot`: step numbers and Done button right.
- [ ] **Step 6:** Commit "Welcome: no hibernation step on desktop Macs".

### Task 6: Docs and texts

**Files:**
- Modify: `docs/brand.md` (first), `docs/architecture.md` (desktop section: no delayed hibernation once adopted, the switch, the welcome's two screens; the `hibernatemode` check paragraph; "Defaults restored on uninstall"), `docs/macos-behavior.md` (item 5 and a new "Hybrid sleep on the Intel Mac mini" section: both 2026-12-18 runs, "Hibernate read took" at every wake, the `man pmset` mismatch for mode 3), `docs/user-guide.md`, `docs/test-plans/manual-desktop-mac-mini.md`, `docs/test-plans/full.md`, `TODO.md` (remove the "Later" item; add "check hybrid sleep on an Apple silicon desktop before 2.1.0" dated 2026-12-18, naming the test script handed to the owner), new `docs/release-notes/2.1.0.md` (desktop Macs: hybrid sleep switch, on by default and after the update unless "Never" was chosen; no delayed hibernation on desktops; uninstall puts the previous mode back).
- Do not touch `docs/release-notes/2.0.2.md`.

- [ ] **Step 1:** `docs/brand.md`: one desktop line ("On a Mac mini, Mac Studio or iMac, hybrid sleep keeps your work through a power cut.") in the English and French blocks; laptop texts unchanged.
- [ ] **Step 2:** The other docs as listed; the run's rulings go next to the spec in `docs/superpowers/specs/`.
- [ ] **Step 3:** `scripts/test.sh` and `python3 scripts/localization.py` - expected: pass.
- [ ] **Step 4:** Commit "Docs: hybrid sleep on desktop Macs".
