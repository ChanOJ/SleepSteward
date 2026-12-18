# Lock on sleep: from a switch to the macOS setting - Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace "Lock the screen when your Mac sleeps" with a row that shows the macOS "Require
password after screen saver begins or display is turned off" value and opens Lock Screen
settings; warn once the people who had the switch on when macOS does not protect them.

**Architecture:** Parsing of `sysadminctl -screenLock status` and the one-time warning decision live
in `SleepStewardAppCore` (tested). The app reads the value with the other health facts
(`SystemProbe.sleepState`), shows it in `LockBeforeSleepRow`, and runs the migration once at
launch. `SleepLock` and the lock before Sleep Now / Hibernate Now are removed.

**Tech Stack:** Swift 6, SwiftPM, SwiftUI, Swift Testing (`scripts/test.sh`).

**Spec:** approved by the owner on 2026-12-18 as before/after screenshots plus these points (no
design file, `macos-app` skill rule):
- Row title "Require password after screen sleep"; value "Immediately", "After 5 seconds" (any
  duration), "Never", none when unknown; button "Change…" (help "Open Lock Screen Settings")
  opens `openLockScreenSettings()`. Note: `As set in Lock Screen settings: "Require password after
  screen saver begins or display is turned off".` (macOS's own translation of the quoted setting
  in each language, from `LockScreen.appex` `Localizable.loctable`).
- Same places as the switch: General on a desktop Mac, Safety > "Screen lock" on a laptop; full
  edition only (Lite unchanged).
- Migration (choice A): once, if `lockBeforeSleep` was true, warn by notification when the macOS
  value is off, unknown, or longer than 60 s; the notification opens Lock Screen settings. Then
  remove the `lockBeforeSleep` key.
- Removed: `SleepLock`, `lockFirstIfAsked` (Sleep Now and Hibernate Now sleep at once). Kept:
  "Lock the screen when the lid closes", `ScreenLocker`. No daemon change.

## Global Constraints

- Every new or changed UI string ships in de, es, fr, ja, zh-Hans (`scripts/localization.py` clean);
  German, Spanish, Chinese informal "you", French "vous". Public text: straight quotes, `...`
  only where Apple writes `…` ("Change…" stays as is).
- Run tests with `scripts/test.sh`, never `swift test`. Restore `Package.resolved` after a plain
  `swift build`.
- Logic in `SleepStewardAppCore`, tested first; view and `AppModel` glue may skip tests (TDD
  exception of 2026-12-17).
- `sysadminctl` prints its answer on standard error, prefixed with a date and process
  ("2026-12-18 15:45:45.149 sysadminctl[14962:2935770] screenLock delay is 5 seconds").

## Review Focus

- `sysadminctl` output when the lock is off is not seen yet: any unparsed text is `unknown`, and
  `unknown` warns (Task 1 test).
- `sysadminctl` missing, failing or slow: health read must not hang (10 s timeout) and the row shows
  no value (Task 2).
- `screenLock is immediate` wording guess: also accept "delay is 0 seconds" as immediate (Task 1).
- Migration runs only once even if the notification cannot be posted (key removed first; Task 3).
- Development runs (`--preview-settings`) must not run the migration nor touch the real key (Task 3).

---

### Task 1: `ScreenLockDelay` parsing and warning decision

**Files:**
- Create: `Sources/SleepStewardAppCore/ScreenLockDelay.swift`
- Test: `Tests/SleepStewardTests/ScreenLockDelayTests.swift`

**Interfaces:**
- Produces:
  - `public enum ScreenLockDelay: Equatable, Sendable { case immediate, after(seconds: Int), off, unknown }`
  - `public init(sysadminctlOutput: String)`
  - `public var warnsFormerLockUser: Bool` (true for `.off`, `.unknown`, `.after(s)` with `s > 60`)

- [ ] **Step 1: Write the failing tests**

```swift
@Test func parsesDelay() {
    let line = "2026-12-18 15:45:45.149 sysadminctl[14962:2935770] screenLock delay is 5 seconds\n"
    #expect(ScreenLockDelay(sysadminctlOutput: line) == .after(seconds: 5))
    #expect(ScreenLockDelay(sysadminctlOutput: "x screenLock delay is 3600 seconds") == .after(seconds: 3600))
}
@Test func parsesImmediateAndOff() {
    #expect(ScreenLockDelay(sysadminctlOutput: "x screenLock delay is 0 seconds") == .immediate)
    #expect(ScreenLockDelay(sysadminctlOutput: "x screenLock is immediate") == .immediate)
    #expect(ScreenLockDelay(sysadminctlOutput: "x screenLock is off") == .off)
    #expect(ScreenLockDelay(sysadminctlOutput: "") == .unknown)
    #expect(ScreenLockDelay(sysadminctlOutput: "Error: something") == .unknown)
}
@Test func warnsOnlyWhenNotProtectedSoon() {
    #expect(!ScreenLockDelay.immediate.warnsFormerLockUser)
    #expect(!ScreenLockDelay.after(seconds: 60).warnsFormerLockUser)
    #expect(ScreenLockDelay.after(seconds: 300).warnsFormerLockUser)
    #expect(ScreenLockDelay.off.warnsFormerLockUser)
    #expect(ScreenLockDelay.unknown.warnsFormerLockUser)
}
```

- [ ] **Step 2: Run `scripts/test.sh --filter ScreenLockDelay`** (or the whole suite if the script
  takes no filter). Expected: FAIL, `ScreenLockDelay` not defined.
- [ ] **Step 3: Implement** in `ScreenLockDelay.swift`: regex `screenLock delay is (\d+) seconds`
  (0 is `.immediate`), else "screenLock is immediate" / "screenLock is off", else `.unknown`.
- [ ] **Step 4: Run the tests.** Expected: PASS.
- [ ] **Step 5: Commit** `ScreenLockDelay: read macOS's screen lock delay from sysadminctl`.

### Task 2: Read the delay with the health facts

**Files:**
- Modify: `Sources/SleepStewardAppCore/HealthCheck.swift` (`SystemSleepState.screenLock: ScreenLockDelay?`, init parameter `screenLock: ScreenLockDelay? = nil`, nil = not read)
- Modify: `Sources/SleepSteward/SystemProbe.swift`
- Modify: `Sources/SleepSteward/AppModel+Diagnostics.swift` (preview value `.after(seconds: 5)`)
- Test: `Tests/SleepStewardTests/DiagnosticsTests.swift`

**Interfaces:**
- Consumes: `ScreenLockDelay(sysadminctlOutput:)`.
- Produces: `SystemSleepState.screenLock`; `SystemProbe.screenLockDelay() async -> ScreenLockDelay` (full edition).

- [ ] **Step 1: Failing test** `systemStateKeepsScreenLock`: `SystemSleepState(screenLock: .off).screenLock == .off`, and `SystemSleepState(pmsetOutput: "displaysleep 10").screenLock == nil`.
- [ ] **Step 2: Run it.** Expected: FAIL (no member `screenLock`).
- [ ] **Step 3: Implement** the property; in `SystemProbe` add an option to `run` that returns
  standard error instead of standard output (`captureErrors: Bool = false`), call
  `/usr/sbin/sysadminctl -screenLock status` with timeout 10, failure maps to `.unknown`; set it in
  the full edition's `sleepState()`. Store edition: leave nil.
- [ ] **Step 4: Run the suite.** Expected: PASS.
- [ ] **Step 5: Commit** `Health facts: read the screen lock delay`.

### Task 3: The row, the migration, the removals

**Files:**
- Modify: `Sources/SleepSteward/SettingsTabs.swift` (`LockBeforeSleepRow` becomes `ScreenLockRow(model:)`, an `OptionRow` like `inactiveRow` in `SettingsView.swift`)
- Modify: `Sources/SleepSteward/SettingsView.swift` (call site), `Sources/SleepSteward/AppModel+Settings.swift` (remove `lockFirstIfAsked`, `lockBeforeSleepDelay`; Sleep Now / Hibernate Now call `update` directly)
- Delete: `Sources/SleepSteward/SleepLock.swift`; its use in `SleepStewardApp.swift`
- Create: `Sources/SleepSteward/FormerLockMigration.swift` (`enum FormerLockMigration { static func run(delay: ScreenLockDelay) }`: if `UserDefaults` bool `lockBeforeSleep` is true and not a development run, remove the key, then post the notification when `delay.warnsFormerLockUser`; tapping it opens Lock Screen settings, as `KeychainWarning` and the existing notification delegate do)
- Modify: `Sources/SleepSteward/AppModel.swift` (`DefaultsKey.lockBeforeSleep` kept only as the migration's key, removed from the reset lists)
- Modify: `Localization/*/Localizable.strings` (six languages: drop the switch strings, add title, note, "After %@", notification title and body)

Run the migration after the first `readHealthFacts()` that has `system?.screenLock`.

Copy (English):
- title: `Require password after screen sleep`
- value: `Immediately`, `After %@` (duration from `DateComponentsFormatter`, `.full`, hours/minutes/seconds), `Never`
- notification title: `Your Mac no longer locks on its own when it sleeps`
- notification body: `Sleep Steward now follows the macOS setting "Require password after screen saver begins or display is turned off". Click to set it in Lock Screen settings.`
- French title: `Exiger le mot de passe après la mise en veille de l'écran`

- [ ] **Step 1:** Make the changes above; `swift build` must pass, then restore `Package.resolved`.
- [ ] **Step 2:** `python3 scripts/localization.py` reports nothing; `scripts/test.sh` passes
  (update `JournalSourcesTests.sleepRequestedByTheAppIsNotJournaledTwice` comment only: the
  behavior it tests stays).
- [ ] **Step 3:** `scripts/build-app.sh`, then `scripts/screenshots.sh --all <scratch> --lang "en fr" --appearance light --shots "safety general-desktop"`; compare with the approved "after" shots.
- [ ] **Step 4:** The migration's decision is `ScreenLockDelay.warnsFormerLockUser` (tested in
  Task 1); the glue is checked by reading. Add a manual check to `docs/test-plans/manual-full.md`
  (an installed build with `lockBeforeSleep` true and the macOS setting at "Never": one
  notification, not at the next launch).
- [ ] **Step 5: Commit** `Lock on sleep: show the macOS setting instead of a switch`.

### Task 4: Docs and test plans

**Files:** `docs/architecture.md` (lock section, "General" section), `docs/user-guide.md`,
`docs/macos-behavior.md` (`sysadminctl -screenLock status` fact, stderr, no admin, seen
2026-12-18), `docs/test-plans/full.md` (F-SAF-3 and the General desktop row),
`docs/test-plans/manual-desktop-mac-mini.md` (steps at lines ~139 and ~183),
`docs/release-notes/2.1.0.md`, `TODO.md` (close the item; screenshot item loses the lock example),
`docs/superpowers/plans/...-rulings.md` for decisions taken on the owner's behalf.

- [ ] **Step 1:** Edit; **Step 2:** commit `Docs: lock on sleep follows the macOS setting`.
