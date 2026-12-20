# Custom shortcuts: rulings taken during the implementation (2026-12-20)

- The rows went to the App tab, where the "Keyboard shortcuts" switch was (the proposal said
  General by mistake).
- The menu shows a custom shortcut as a key equivalent only for a character key; an F key or an
  arrow still works, with nothing shown next to the item.
- "Space" is the one special key name that is translated; the others are symbols (↩ ⇥ ⌫ ⎋ ⌦ ↖ ↘
  ⇞ ⇟ ← → ↓ ↑) or F1-F20.
- A reset (↺) refused because the other field already holds the default keeps the current
  shortcut silently.
- The recorder was not tried by hand here: a development run shares the installed app's
  preferences. F-APP-1b in `docs/test-plans/full.md` covers it on the next candidate.
