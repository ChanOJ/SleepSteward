# Hybrid sleep on desktop Macs: rulings of the build (2026-12-18)

Decisions taken during the plan run on the owner's behalf, next to the
[design](2026-12-18-desktop-hybrid-sleep-design.md). Each says what was decided and why; the cost
if wrong is small in every case.

- **First-run tests target `FirstRunSettings`.** `FirstRunSettings.apply(..., hibernateDelayMinutes:
  Int?, ...)` in `SleepStewardAppCore` is tested; `nil` keeps the delay, and
  `FirstRunResult.hibernateDelayMinutes` becomes `Int?`. The plan named `FirstRunResult`, which
  lives in the executable target (untestable); `FirstRunSettings` is the testable merge.
- **State is saved right after the original is recorded.** A restart before the next phase change
  would otherwise adopt the Mac again from an already changed `hibernatemode`, and record the wrong
  original. Cost: one extra state write.
- **`apply(settings:)` sets the mode only when the switch value changes.** The design says never
  fight another tool: an unrelated settings change must not overwrite a mode another tool set.
  Cost: a person must toggle the switch to set 25 again (Diagnostics says so).
- **Spanish label is "Reposo híbrido", not "Suspensión híbrida".** The glossary translates Sleep as
  "Reposo" and is binding. The glossary gets a "Hybrid sleep" row in each language
  (`docs/localization.md`).
- **`docs/functional-spec.md` follows too.** Wherever it describes the desktop welcome or delayed
  hibernation on desktop Macs (new row B1b, first run, main window): design docs change in the same
  pull request as the behavior.
- **The desktop approval screen no longer says "hibernate".** It reads "To put your Mac to sleep
  and keep your work through a power cut, ...": the design never calls hybrid sleep hibernation.
  The translations are the build's own, not checked by a native speaker.
- **The menu header's hybrid sleep line uses `bolt.shield`, not the snowflake.** The snowflake
  stays for hibernation (portables, and desktops where hybrid sleep is unavailable).
- **The desktop original supersedes a pending `savedHibernateMode` on uninstall,** and a status
  whose original could not be put back reports `restoreIncomplete`, so the app keeps the daemon
  rather than leave `hibernatemode 25` behind without saying so.
