# Lock on sleep follows the macOS setting: rulings (2026-12-18)

Decisions taken during the plan run on the owner's behalf
(plan: `2026-12-18-lock-screen-setting-row.md`). Each one says what it costs if wrong.

- **Migration at app launch.** The plan said to run it after `readHealthFacts()`. It runs from
  `AppDelegate`, through `FormerLockMigration.run(notifier:)`, because health facts are read only
  when Settings opens. If wrong: none.
- **The notification goes through `Notifier`.** New id `former-lock`; a click opens Lock Screen
  settings in the existing delegate. If wrong: none.
- **`lockBeforeSleep` stays in `DefaultsKey.all`.** It is only dropped from `preferences`, so
  uninstall still removes the key on a Mac that never launched 2.1.0. If wrong: none.
- **Mac mini plan, section 5 (keychain warning).** It has no trigger left on a desktop: the switch
  it used is gone. The section now holds a note; a new section 5b covers the migration. If wrong:
  the keychain warning goes untested on desktops.
- **Regex literal.** Written `#/.../#`: bare regex literals are off in this package. If wrong: none.
