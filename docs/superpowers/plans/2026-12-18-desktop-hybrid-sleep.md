# Hybrid Sleep on Desktop Macs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** On a desktop Mac, Sleep Steward manages `hibernatemode` (0 by default, 25 for a new "Hybrid sleep" choice), preselects hybrid sleep, and restores the original mode on uninstall.

**Architecture:** The daemon's `PowerController` records the desktop's original mode once (new `PersistedState` field), sets the mode the delay setting implies (`hibernateDelayMinutes == 0` means hybrid sleep), and puts the original back in `restoreDefaults`. `DaemonStatus` carries the original so the app knows hybrid sleep is available. The app turns the desktop's "Hibernate" picker into "After sleeping", adapts the welcome, menu header, Hibernate Now and diagnostics.

**Tech Stack:** Swift 6, SwiftPM, SwiftUI/AppKit, swift-testing (`scripts/test.sh`), `scripts/localization.py`.

**Spec:** `docs/superpowers/specs/2026-12-18-desktop-hybrid-sleep-design.md`

## Global Constraints

- Desktop = `!effects.hasLid` (daemon) / `!Mac.hasLid` (app). Portables: no behavior change.
- Modes: hybrid sleep = `HibernateMode.hibernate` (25); every other desktop choice = 0.
- Full edition only: UI changes behind `Edition.current.hasBackgroundService`.
- Never call hybrid sleep "hibernation" in UI text. English name "Hybrid sleep"; French "Veille hybride".
- Every new or changed string in de, es, fr, ja, zh-Hans in the same task (`scripts/localization.py` must report nothing). French "vous"; de/es/zh informal "you". Public text: keyboard characters only (`"`, `'`, `-`, `...`), inclusive wording.
- `SleepStewardShared` changes change the daemon; app-only logic goes in `SleepStewardAppCore`.
- Tests: `scripts/test.sh` (never plain `swift test`). TDD strict; few-line changes in the `SleepSteward` executable target are the AGENTS.md exception.
- Never fight another tool: the expected mode is set only on takeover and when settings change, never on a wake.

## Review Focus

1. `hibernatemode` unreadable at takeover (Apple silicon Mac mini without the setting): nothing recorded, nothing set, hybrid sleep not offered, retried at the next start. Test in Task 2.
2. Update from 2.0.x on a desktop already at 25 with a delay of 60: after start the saved settings say 0 (hybrid), mode stays 25, original recorded as 25. Test in Task 2.
3. Delayed hibernation on a desktop at mode 0: the temporary 25 is still put back to 0 at wake (not to the original, not left at 25). Test in Task 2.
4. Uninstall when `setHibernateMode(original)` fails: `restoreDefaults` returns false and the original stays recorded. Test in Task 2.
5. A desktop at 25 by another tool while the setting says a delay: no wake ever sets 0; diagnostics warn. Tests in Tasks 2 and 3.

---

### Task 1: Shared model: original mode, expected mode, status field

**Files:**
- Modify: `Sources/SleepStewardShared/Models.swift`
- Test: `Tests/SleepStewardTests/SettingsModelTests.swift`, `Tests/SleepStewardTests/EncodingTests.swift`

**Interfaces:**
- Produces:
  - `PersistedState.desktopOriginalHibernateMode: Int?` (init parameter defaulted to nil; decodes from files without the key). Doc: "`hibernatemode` found when Sleep Steward took over a desktop Mac, put back on uninstall; nil on portables or before takeover."
  - `HibernateMode.desktopMode(delayMinutes: Int) -> Int`: `delayMinutes == 0 ? HibernateMode.hibernate : 0`.
  - `HibernateMode.hybridSleepMinutes = 0` (documents the meaning of 0 on a desktop).
  - `DaemonStatus.desktopOriginalHibernateMode: Int?` (optional, decodes from older daemons as nil).

- [ ] **Step 1: Write failing tests**
  - `desktopModeIs25OnlyForHybridSleep`: `desktopMode(delayMinutes: 0) == 25`; for `[5, 60, 240, SleepStewardSettings.never]` it is 0.
  - `persistedStateWithoutDesktopOriginalDecodes`: decoding `{"phase":"idle"}`-style JSON from the current format gives `desktopOriginalHibernateMode == nil`; a round trip with 3 keeps 3.
  - `statusWithoutDesktopOriginalDecodes`: an encoded `DaemonStatus` JSON without the key decodes with nil.
- [ ] **Step 2:** `scripts/test.sh` - expected: the three tests fail to compile.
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
  - `PowerController.adoptDesktopHibernateMode() -> SleepStewardSettings?` (public): on a desktop with no original recorded, reads the mode (twice, as `hibernate()` does); unreadable -> logs, returns nil, changes nothing. Records the original in `state` and saves. If the mode is 25 and `settings.hibernateDelayMinutes != 0`, sets it to 0 in `settings` and returns the new settings; otherwise sets the mode to 0 when it is not 0 and returns nil. On a portable or with an original already recorded: returns nil, does nothing.
  - `DaemonService.start` path (`main.swift`): after `controller.start()`, call it; when it returns settings, save them like `apply(_:)` does (store, log). `status()` fills `desktopOriginalHibernateMode` from `controller.state`.

- [ ] **Step 1: Write failing tests** (desktop helper sets `effects.hasLid = false`; reuse `desktop(delayMinutes:)`):
  - `takeoverRecordsTheOriginalAndSetsZero`: mode 3, delay 60 -> after adopt, mode 0, `state.desktopOriginalHibernateMode == 3`, returns nil.
  - `takeoverAt25SelectsHybridSleep`: mode 25, delay 60 -> mode 25, original 25, returned settings have delay 0, `controller.settings.hibernateDelayMinutes == 0`.
  - `takeoverRunsOnce`: second call with mode 3 changed by hand -> nothing set, original unchanged.
  - `takeoverWithUnreadableModeChangesNothing`: `hibernateModeReadFails = true` -> nil, no original, mode untouched; a later call with reads working records it.
  - `portableNeverAdopts`: `hasLid = true` -> nil, no original, mode 3 untouched.
  - `choosingHybridSleepSets25` / `choosingADelaySetsZero`: `apply(settings:)` with delay 0 -> mode 25; then delay 60 -> mode 0. Not done on a portable, not done before adoption.
  - `masterSwitchKeepsTheMode`: hybrid sleep, `apply` with `enabled: false` -> mode stays 25.
  - `aWakeNeverSetsTheExpectedMode`: hybrid chosen, mode set to 0 by "another tool" (`effects.hibernateMode = 0`), `systemWillSleep()` + `systemDidWake()` -> mode still 0.
  - `delayedHibernationRestoresZero`: delay 10, mode 0, run the scheduled hibernation (existing `theScheduledWakeHibernatesThenRestoresTheMode` pattern) -> after wake mode 0.
  - `restoreDefaultsPutsBackTheOriginal`: original 3, hybrid on (mode 25) -> `restoreDefaults()` true, mode 3, original nil.
  - `restoreDefaultsKeepsTheOriginalWhenRefused`: `setModeFails = true` -> false, original still 3.
  - Replace `aSleepInHibernateMode25IsJournaledAsAHibernation` by `aHybridSleepIsJournaledAsASleep`: desktop, `publishedMode = 25` -> kinds `[.sleep]`. Add `aPortableIn25IsJournaledAsAHibernation` (`hasLid = true`) -> `[.hibernate, .sleep]` (current behavior kept).
- [ ] **Step 2:** `scripts/test.sh` - expected: new tests fail.
- [ ] **Step 3:** Implement in `PowerController`:
  - `adoptDesktopHibernateMode()` as above.
  - `apply(settings:)`: after the existing restore, if `!effects.hasLid`, an original is recorded and the current mode differs from `HibernateMode.desktopMode(delayMinutes:)`, set it (log "hybrid sleep on/off: hibernatemode N").
  - `restoreDefaults()`: after `restoreHibernateMode()`, if an original is recorded, set it when the current mode differs; clear it on success; `complete` also requires it nil.
  - `systemWillSleep()`: record `.hibernate` for a published 25 only when `effects.hasLid`; update the comment (desktop mode 25 is hybrid sleep: the Mac keeps power).
  - `desktopHibernationDelay` comment: "None in hybrid sleep (mode 25)".
  - Wire `main.swift` (adopt after start, save returned settings, status field).
- [ ] **Step 4:** `scripts/test.sh` - expected: all pass.
- [ ] **Step 5:** Commit "Daemon: hybrid sleep on desktop Macs, original mode restored on uninstall".

### Task 3: Diagnostics

**Files:**
- Modify: `Sources/SleepStewardAppCore/HealthCheck.swift`, `Sources/SleepStewardAppCore/DiagnosticsReport.swift`, `Sources/SleepSteward/DiagnosticsTab.swift`, `Sources/SleepSteward/Localization/*.lproj`
- Test: `Tests/SleepStewardTests/DiagnosticsTests.swift`

**Interfaces:**
- Consumes: `DaemonStatus.desktopOriginalHibernateMode`, `HibernateMode.desktopMode(delayMinutes:)`.
- Produces: `HealthFacts.expectedHibernateMode: Int?` (computed: desktop, original recorded -> `desktopMode(delayMinutes: status.settings.hibernateDelayMinutes)`, else nil).

- [ ] **Step 1: Write failing tests**
  - `desktopModeOtherThanExpectedWarns`: desktop facts (`portable: false`), status idle, original 0, delay 0, mode 0 -> `.hibernateMode` is `.warning`; mode 25 -> `.ok`.
  - `desktopWarnsOnlyAtRest`: same mismatch with phase `.hibernating` -> `.ok`.
  - `desktopBeforeTakeoverKeepsTheOldRule`: original nil, mode 25 -> `.ok`.
  - `portableRuleUnchanged`: existing portable tests still pass untouched.
  - Report: `reportNamesExpectedAndOriginalModes`: the head contains `hibernatemode: 0 (expected 25, original 3)` for a desktop with both known; unchanged format otherwise.
- [ ] **Step 2:** `scripts/test.sh` - expected: fail.
- [ ] **Step 3:** Implement the rule in `HealthCheck` (desktop with expected mode: warning when idle and mode differs; otherwise the current rule) and the report line.
- [ ] **Step 4:** `DiagnosticsTab`: when `expectedHibernateMode` is set, the warning title is "The hibernation mode was changed by another app or tool", the explanation "Sleep Steward set \"hibernatemode\" to N for your choice in Settings. To set it again, choose another option and back, or run in Terminal: <command>", and `hibernateCommand` uses the expected mode. Translations in the five languages.
- [ ] **Step 5:** `scripts/test.sh` and `python3 scripts/localization.py` - expected: pass, nothing reported.
- [ ] **Step 6:** Commit "Diagnostics: expected hibernatemode on desktop Macs".

### Task 4: Settings, menu, Hibernate Now

**Files:**
- Create: `Sources/SleepStewardAppCore/HybridSleep.swift`
- Modify: `Sources/SleepSteward/SettingsView.swift`, `Sources/SleepSteward/AppModel+Text.swift`, `Sources/SleepSteward/StatusMenu.swift`, `Sources/SleepSteward/GlobalHotKeys.swift` (or its caller), `Sources/SleepSteward/Localization/*.lproj`
- Test: `Tests/SleepStewardTests/HybridSleepTests.swift`

**Interfaces:**
- Consumes: Tasks 1-2.
- Produces (AppCore, `public enum HybridSleep`):
  - `static func isAvailable(hasLid: Bool, status: DaemonStatus?) -> Bool`: `!hasLid && status?.desktopOriginalHibernateMode != nil`.
  - `static func isChosen(hasLid: Bool, status: DaemonStatus?) -> Bool`: available and `status.settings.hibernateDelayMinutes == 0`.
  - `static func isActive(hasLid: Bool, status: DaemonStatus?) -> Bool`: chosen and `status.hibernateMode == HibernateMode.hibernate`.
  - `static func delayChoices(hasLid: Bool, hybridAvailable: Bool, current: Int) -> [Int]` (moved from `SettingsView.delayChoices`, which then calls it): 0 offered on a portable or when hybrid is available; current value inserted as today.

- [ ] **Step 1: Write failing tests** for the four functions: portable never available; desktop without original not available; chosen needs delay 0; active needs mode 25; `delayChoices(hasLid: false, hybridAvailable: true, current: 60).first == 0`, `(hasLid: false, hybridAvailable: false, current: 60)` has no 0, portable unchanged.
- [ ] **Step 2:** `scripts/test.sh` - expected: fail.
- [ ] **Step 3:** Implement `HybridSleep`.
- [ ] **Step 4:** UI (executable target, few-line changes):
  - Picker title on a desktop with hybrid available: "After sleeping"; option 0 titled "Hybrid sleep" there (`AppModel.delayTitle` gains a `hybrid: Bool` parameter or a desktop variant), other options as today. Footnote for hybrid chosen: "Your \(Mac.name) also saves its memory to disk as it goes to sleep, so your work survives a power cut." plus a `HelpButton` (i) with the same text and "It wakes up at once, unless the power was cut." Footnote for delays unchanged.
  - `menuDetail` on a desktop: `HybridSleep.isActive` -> "Hybrid sleep: survives a power cut"; chosen but not active -> nil (diagnostics warns); delays unchanged.
  - Hibernate Now menu item and ⇧⌃⌘S hot key not added when `HybridSleep.isChosen`; the shortcuts note then reads "⌃⌘S: Sleep Now. In every app." Re-register hot keys when the setting changes.
- [ ] **Step 5:** Translations; `scripts/test.sh`, `python3 scripts/localization.py` - expected: pass.
- [ ] **Step 6:** Check with a development run `--desktop` (`docs/dev-workflow.md`) and `--dump-accessibility`: picker title and options, footnote, menu header, no Hibernate Now in hybrid sleep.
- [ ] **Step 7:** Commit "Settings and menu: hybrid sleep on desktop Macs".

### Task 5: Welcome

**Files:**
- Modify: `Sources/SleepSteward/WelcomeView.swift`, `Sources/SleepSteward/AppModel.swift`, `Sources/SleepSteward/Localization/*.lproj`
- Test: `Tests/SleepStewardTests/FirstRunSettingsTests.swift`

**Interfaces:**
- Consumes: `HybridSleep.isAvailable`.
- Produces: `FirstRunResult` unchanged; `AppModel.firstRunDelay` starts at 0 on a desktop (`Mac.hasLid == false`), at the default elsewhere (also in the reset at `AppModel.swift:661`).

- [ ] **Step 1: Write failing test** `desktopFirstRunDefaultsToHybridSleep` in `FirstRunSettingsTests` against the AppCore function that builds settings from `FirstRunResult` (if the default lives only in the executable target, add `HybridSleep.firstRunDelay(hasLid:hybridAvailable:) -> Int` in AppCore: 0 for an available desktop, `defaultDelayMinutes` otherwise, and test that).
- [ ] **Step 2:** `scripts/test.sh` - expected: fail.
- [ ] **Step 3:** Implement; `desktopHibernationStep` when hybrid is available: heading "Should your \(Mac.name) keep your work through a power cut?", detail "With hybrid sleep, it saves its memory to disk as it goes to sleep: if the power is cut, your work is still there. It wakes up at once otherwise.", cards "Use hybrid sleep" (symbol `bolt.shield`, detail "Recommended. Your work survives a power cut.", delay 0) and "Never" (as today); footnote "In Settings, you can also make it hibernate after 5 minutes to 4 hours." When not available: the current step unchanged.
- [ ] **Step 4:** Translations; `scripts/test.sh`, `python3 scripts/localization.py` - expected: pass.
- [ ] **Step 5:** Development run `--desktop` with the welcome forced (see `docs/dev-workflow.md`), check the step; desktop shots in `scripts/screenshots.sh` updated.
- [ ] **Step 6:** Commit "Welcome: hybrid sleep on desktop Macs".

### Task 6: Docs and texts

**Files:**
- Modify: `docs/brand.md` (first), `docs/architecture.md` (desktop section, `hibernatemode` check paragraph, "Defaults restored on uninstall"), `docs/macos-behavior.md` (item 5 and a new "Hybrid sleep on the Intel Mac mini" section with both 2026-12-18 runs and the `man pmset` mismatch), `docs/user-guide.md`, `docs/test-plans/manual-desktop-mac-mini.md` and `docs/test-plans/full.md`, `TODO.md` (remove the "Later" item, add "check hybrid sleep on an Apple silicon desktop before 2.1.0" dated 2026-12-18 with the test script's role), new `docs/release-notes/2.1.0.md` (desktop Macs: mode 0 or 25 as chosen, hybrid sleep preselected, owners at 25 keep it, uninstall puts the previous mode back).
- Do not touch `docs/release-notes/2.0.2.md`.

- [ ] **Step 1:** `docs/brand.md`: one desktop line ("On a Mac mini, Mac Studio or iMac, hybrid sleep keeps your work through a power cut.") in English and French blocks; laptop texts unchanged.
- [ ] **Step 2:** The other docs as listed; the plan's rulings go in the spec's folder (`docs/superpowers/specs/`), next to the spec.
- [ ] **Step 3:** `scripts/test.sh` and `python3 scripts/localization.py` - expected: pass.
- [ ] **Step 4:** Commit "Docs: hybrid sleep on desktop Macs".
