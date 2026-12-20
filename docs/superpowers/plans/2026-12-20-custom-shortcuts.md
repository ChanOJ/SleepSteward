# Custom keyboard shortcuts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let the person change or remove the Sleep Now and Hibernate Now shortcuts.

**Architecture:** The shortcut value, its validation, its storage and its symbols live in
`SleepStewardAppCore` (tested). The executable target adds an AppKit recorder field, the Carbon
registration and the layout-dependent key names.

**Tech Stack:** Swift 6, SwiftUI with AppKit, Carbon hot keys, Swift Testing (`scripts/test.sh`).

**Spec:** `docs/superpowers/specs/2026-12-20-custom-shortcuts-design.md`

## Global Constraints

- Command Line Tools only: no `@State`, so view state lives in `AppModel` or the AppKit view.
- Every UI string is in de, es, fr, ja and zh-Hans; `scripts/localization.py` stays clean.
- Defaults are ⌃⌘S (`kVK_ANSI_S` = 1, control+command = 0x1100) and ⇧⌃⌘S (0x1300).
- Carbon flags: cmdKey 0x100, shiftKey 0x200, optionKey 0x800, controlKey 0x1000.

## Review Focus

- Recording ⌃⌘S must not put the Mac to sleep: hot keys are suspended while recording.
- A refused shortcut keeps the old one, and that one is still registered afterwards.
- A 2.0.x switch left off: both fields read "None" and nothing is registered.
- Hybrid sleep turned on while a Hibernate Now shortcut is set: the shortcut is unregistered and
  its row hidden.
- A non-QWERTY layout: the field names the character the key types (AZERTY's A key shows "A").

---

### Task 1: KeyShortcut in AppCore

**Files:** Create `Sources/SleepStewardAppCore/KeyShortcut.swift`, `Tests/SleepStewardTests/KeyShortcutTests.swift`.

**Produces:**
- `struct KeyShortcut: Equatable, Sendable { keyCode: UInt32; modifiers: UInt32 }`;
- `static let sleepDefault`, `static let hibernateDefault`;
- `var modifierSymbols: String`;
- `static func specialKeyName(keyCode: UInt32) -> String?`;
- `var stored: [String: Int]` and `init?(stored: [String: Int])`;
- `static func resolve(stored: [String: Int]?, legacyEnabled: Bool, fallback: KeyShortcut) -> KeyShortcut?`;
- `enum Validation { case accepted, needsModifier, sameAsOther }`;
- `static func validate(_ new: KeyShortcut, other: KeyShortcut?) -> Validation`.

- [ ] Tests:
  - symbols for 0x1300 are "⌃⇧⌘" and for 0x1900 "⌃⌥⌘";
  - `specialKeyName(122)` is "F1", 49 is "Space" and 0 is nil;
  - the stored dictionary round-trips, and `[:]` yields nil;
  - `resolve(nil, true, d)` is d, `resolve(nil, false, d)` is nil, `resolve([:], true, d)` is nil, and a custom value wins;
  - `validate`: shift alone gives needsModifier, equal to the other gives sameAsOther, ⌥⌘P gives accepted.
- [ ] Watch them fail, implement, watch them pass, commit.

### Task 2: Registration and menu

**Files:** `GlobalHotKeys.swift`, `SleepStewardApp.swift`, `StatusMenu.swift`, `AppModel.swift`
(`DefaultsKey.sleepNowShortcut`, `hibernateNowShortcut`, `AppModel.sleepShortcut` and
`hibernateShortcut`, read through `resolve`).

- [ ] Write `update(sleep:hibernate:)`, `suspend()`, `resume()` and `canRegister(_:)`.
- [ ] The observer re-registers on a defaults change and on the hybrid sleep state.
- [ ] The menu items take their key equivalent from the shortcut (a character key only).
- [ ] Build, then commit.

### Task 3: Recorder field and App tab

**Files:** Create `ShortcutRecorder.swift`; modify `SettingsView.swift` (`AppTab`) and the five
`Localizable.strings`.

- [ ] `ShortcutRecorderField(shortcut:, onChange: (KeyShortcut?) -> String?)`: the closure returns
  an error message, or nil once saved.
- [ ] Rows, reset button, note. Remove the switch and its strings.
- [ ] Localization clean, build, snapshot of the App tab, commit.

### Task 4: Docs and test plans

- [ ] Update the user guide (lines 53 and 216), the spec I1, `architecture.md` (shortcuts), the
  test plans (`full.md` 255, `lite.md` L-APP-1, manual), the 2.1.0 release notes, `TODO.md`,
  `scripts/screenshots.sh` (explicit defaults) and `DefaultsKey.preferences`.
- [ ] Full tests, then commit.
