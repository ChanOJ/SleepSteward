# Custom keyboard shortcuts (2.1.0)

Owner's request (2026-12-20), proposal approved the same day. Discussion 49 (I1) asks for custom
keys. A Stay Awake shortcut stays out of scope.

## What the person sees

- In the App tab, the "Keyboard shortcuts" switch gives way to two recorder rows:
  - "Sleep Now shortcut" [⌃⌘S];
  - "Hibernate Now shortcut" [⇧⌃⌘S], shown only where Hibernate Now exists (full edition, and on
    a desktop Mac only while hybrid sleep is off), the same rule as today's ⇧⌃⌘S.
- The note under the section reads: works in every app; click a shortcut, then type the new
  keys; Delete removes it, Escape cancels.
- Click a field: it reads "Type the shortcut". The keys pressed become the shortcut. Escape
  cancels. Delete or Backspace with no modifier removes the shortcut, and the field then reads
  "None". A click elsewhere, or the window losing focus, also cancels.
- A reset button (↺, help "Restore Default") appears next to a field whose shortcut differs from
  the default.
- Refused, with a short message in the field for 2 s, and the old shortcut kept:
  - no ⌘, ⌃ or ⌥ ("Add ⌘, ⌃ or ⌥");
  - the other field's shortcut ("Already used by Sleep Now" or "Already used by Hibernate Now");
  - a combination another app already registered, when macOS refuses it ("Used by another app").
- While a field records, the global shortcuts are off. Pressing ⌃⌘S to record it must not put
  the Mac to sleep.
- The key shows in the current keyboard layout (AZERTY included). Special keys (F1-F20, arrows,
  Space, Return, Tab, Delete, Escape, Home, End, Page Up, Page Down) use their macOS names or
  symbols. Modifiers come in macOS order: ⌃⌥⇧⌘.
- The menu's Sleep Now and Hibernate Now items show the chosen shortcuts as key equivalents
  (character keys; special keys show none).
- Both editions. Carbon hot keys need no Accessibility permission and work in the sandbox.

## Storage

- New preferences `sleepNowShortcut` and `hibernateNowShortcut`: a dictionary
  `{keyCode, modifiers}` (Carbon virtual key code and Carbon modifier flags). An empty
  dictionary means no shortcut.
- A missing key means the default (⌃⌘S, ⇧⌃⌘S), unless the 2.0.x switch
  `sleepKeyboardShortcuts` is off; then it means no shortcut. The switch is no longer written.
- Both keys join `DefaultsKey.preferences` (uninstall, screenshots). `scripts/screenshots.sh`
  passes the defaults explicitly.

## Code

- `SleepStewardAppCore/KeyShortcut.swift` (tested):
  - `KeyShortcut` holds `keyCode` and `modifiers` (Carbon values) plus the two defaults;
  - `modifierSymbols`, `specialKeyName(keyCode:)`, `stored` and `init?(stored:)`;
  - `resolve(stored:legacyEnabled:fallback:)`;
  - `validate(_:other:)`, which returns `.accepted`, `.needsModifier` or `.sameAsOther`.
- `SleepSteward/GlobalHotKeys.swift`:
  - `update(sleep:hibernate:)`;
  - `suspend()` and `resume()` while a field records;
  - `canRegister(_:)`, which tries registering then unregisters.
- `SleepSteward/ShortcutRecorder.swift`: an `NSViewRepresentable` around an AppKit view that
  takes keyDown and flagsChanged while recording, and names the key with `UCKeyTranslate`.
- `SleepStewardApp.swift`: re-registers on a defaults change. `StatusMenu.swift`: key equivalents.
