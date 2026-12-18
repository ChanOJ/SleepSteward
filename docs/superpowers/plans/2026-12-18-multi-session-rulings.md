# Several sessions on one Mac: rulings made during the plan run

Plan: `2026-12-18-multi-session.md`. Spec: `../specs/2026-12-18-multi-session-design.md`.
Decisions taken on the owner's behalf while executing (2026-12-18), with their cost if wrong.

- **Task 2 test:** the daemon test pins screen-event filtering by account (`appEvent(_:pid:user:)`)
  instead of an app joining the set, which needs a real XPC connection. Cost: the join path is
  checked by reading and by the owner's two-account test only.
- **Task 3 text:** the uninstall confirmation uses one translated string (first sentence plus the
  other-account sentence) rather than two joined texts, so no sentence is built from pieces.
  Cost: the first sentence is translated twice.
- **Task 3 scope:** an app closed by another session's uninstall removes all of its account's
  traces (agent hooks, login item, preferences, `~/Library` leftovers), not only its hooks; the
  service and the app's file stay for that uninstall. Cost: none expected.
- **Task 5:** `firstRunAfterReset` makes a reset in this account ask again even before the reset
  settings reach the status.
- **Final review, Important 1 (fixed):** the "settings already chosen" mark is set by the daemon at
  start for a settings file saved before 2.1 (`markChosenIfSavedBefore`), not by an app after an
  update (lost when the old daemon answered). A reset saves `false`. Cost if wrong: a settings
  file written by something other than an app's change would skip a second account's questions.
- **Final review, Important 2 (fixed):** the welcome's choices are applied only when no account
  chose the settings, or after this account's reset (`FirstRunSettings.appliesChoices`); the
  shared screen replaces any step but the approval.
- **Declined to judge by the reviewer, left to the owner's two-account test:** whether a second
  account sees the service as allowed (`SMAppService` approval), whether App Nap delays a
  background session's poll past the 10 s close limit, `NSApp.terminate` during a modal, and the
  hooks installed for a second account without the welcome's hook note (goal 4).
