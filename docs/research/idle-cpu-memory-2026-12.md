# Idle CPU and memory (2026-12-15)

Measured on the owner's MacBook against KeepingYouAwake, Amphetamine, Adrafinil and Goguma (5 min
at rest, `footprint`). Investigated and fixed in #265, first in `v2.0.2-rc.3`. How the app reads the
service since then: [architecture.md](../architecture.md), "Waiting for the service".

## Result on 2.0.2-rc.3

Checked the same day (build 248, installed from the DMG: Sparkle does not offer candidates), with
KeepingYouAwake, Amphetamine and the Adrafinil and goguma apps quit (their background helpers
still ran): over 3 min at rest, Settings open, app 0.04 %, daemon 0.11 %,
`backgroundtaskmanagementd` and `smd` 0.0 %, about 0.15 % in all against 1.1 % on 2.0.2; 2 BTM
requests a minute from the app (36 before); app wakeups 0.24/s (1.4 before). Memory, Settings
open 1 h: footprint 45 MB throughout, heap +130 KB (+5 MB/h before), no more
`ObservationTracking` growth. Fixed.

## Measurements before the fix

Notes of the day, kept as written; #265 followed them.

- the app (not the daemon) weighed 187 MB (127 MB of it compressed) after 1.8 days of uptime,
  against 21 MB right after a launch: probable leak or unbounded growth (one reading, to confirm
  with `footprint` over hours; find what grows, e.g. with `leaks` or `vmmap`);
- follow-up 2026-12-15 (2.0.2, app launched 2 h before): no growth at rest. `footprint` and
  `heap` every 10 min for 1 h stayed at 28 MB and 71,221 allocations; `leaks` found none. The
  21 -> 28 MB of the first two hours is warm-up. **Growth found with the Settings window
  open**: 28 -> 50 MB in about an hour, heap +166 KB per 2 min at rest (SwiftUI
  `ObservationTracking` dictionaries, `Set<AnyKeyPath>`, closure contexts; reopening the
  window adds CoreSVG symbol objects, ~30 KB each time). Probable cause: every 5 s refresh
  published equal values (`status`, `serviceState`, `launchAtLogin`, `sleepBlockers`), so
  SwiftUI re-evaluated the open window each time and kept tracking state. `perf/idle-cpu`
  publishes only changes; check on a real Mac: Settings open for 1 h, `heap <pid>` every
  10 min, then close it and see whether memory comes back. A preview run cannot show it (the
  off-screen window is not redrawn).
- follow-up 2026-12-15: idle cost measured over 60 s was app 0.3 %, daemon 0.2 %, plus
  `backgroundtaskmanagementd` 0.5 % and `smd` 0.1 % caused by the app: each
  `SMAppService.status` (three every 5 s) makes BTM verify the app's signature again (log:
  `effectiveItemDispositionWithAuditToken pid=<app>`, 12 in 20 s). Fixed on branch
  `perf/idle-cpu`: registrations read every 60 s while the service answers, refresh timer at
  5 s instead of 1 s at rest, `@Published` values and the menu bar image set only when they
  change, AI apps folder scan every 5 min instead of 20 s. To check on a real Mac after
  install: 5 min at rest, `top -stats pid,command,cpu,idlew` for the app, the daemon,
  `backgroundtaskmanagementd` and `smd`, and BTM's log (one request per minute expected).
- idle CPU, app plus daemon, was 0.46 to 0.53 % on a fresh launch over two runs, against
  under 0.05 % for KeepingYouAwake and Amphetamine: find what wakes up while nothing is
  happening. Profiled 2026-12-15 (app only, 90 s, 412 ms of CPU; the daemon runs as root and
  could not be sampled, about 0.1 % in `top`): a 10 ms burst every 5 s is `AppModel.refresh()`
  (two `SMAppService.status` XPC calls to `smd` on the main thread, the assertion read, the hook
  check, the daemon status request), about 45 %; four bursts of 2 s at 16 ms/s, about 35 %, show
  `NSStatusItem _updateReplicants` and `refreshButton()` (cause not proven, other menu bar apps
  may add to it). Probable cause, read in the code: `StatusMenu.swift` calls `refreshButton()` on
  every `model.objectWillChange`, and `status`, `launchAtLogin` and `sleepBlockers` are assigned
  every 5 s even when equal, so the icon image is rebuilt and macOS redraws the status item (the
  `MenuBarIcon.swift` comment measured 4.5 % of a core for such swaps). Ideas, to try in this
  order: set the button image only when the icon state or style changed; assign a `@Published`
  only when the value differs; read `SMAppService.status` less often or off the main thread.
  Check again with 5 min at rest (`footprint` and CPU) against KeepingYouAwake and Amphetamine.
