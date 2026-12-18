# Several sessions on one Mac (design)

Date: 2026-12-18. Status: approach A chosen by the owner; builder check done, owner's answers in. Target: 2.1.x
(full edition only).

## Intent

Make Sleep Steward work the same for everyone on a Mac with several accounts logged in at once
(fast user switching), not for one particular Mac. The owner's principle: everything is common to
the Mac. That covers settings, watched apps and agent hooks, and also which apps Sleep Steward
follows. A session in the background keeps counting. In particular, an AI agent or a watched app
working in a background session must keep the Mac awake.

## What happens today (2.1.0)

- The daemon follows one app process (`DaemonService.appConnected`: `appPID`, `appUser`).
  - A new app that passes `CallerPolicy.mayControl` replaces the followed one.
  - `mayControl` lets through root, the console user and the followed app's user.
  - Effect: the app of the account at the screen takes over, and the app of a background account
    only reads the status.
- When the followed app ends, `controller.setAppRunning(false)`: Sleep Steward goes inactive, even
  when another account's app still runs in the background. That app cannot take over: it is
  neither at the screen nor followed.
- Agent hook events (`XPCServer.agentEvent`) and app events use the same `mayControl`. So an agent
  in a background session, whose account is no longer followed, is refused, and the Mac may
  sleep while it works.
- Watched apps and AI apps: the root daemon lists every process (`ProcessTable`,
  `proc_listallpids`). Apps of every account are seen already, but only while Sleep Steward is
  active (`appRunning`).
- Settings, rules and watched apps are one set for the Mac, kept by the daemon. Agent hooks are
  per account (each home folder's agent config), installed by that account's app.
- Every account's app reads the whole status (`getStatus`, `appStatus`), including other
  accounts' apps and agents.

## Goals

1. **Every running Sleep Steward app is followed.** Sleep Steward is active while at least one
   app runs, in any session (owner, 2026-12-18).
2. **Any account with a running app may control Sleep Steward**, as may the console user.
   Control means settings, Sleep Now, Hibernate Now, Stay Awake, agent and app events.
3. **Agents and watched apps of background sessions keep the Mac awake**, like those of the
   session at the screen.
4. **Agent hooks follow the common switch in every account that runs the app.** When "Stay awake
   while AI agents work" is on, each app installs its own account's missing hooks (as today).
   When the switch is off, each app removes them (new).
5. The status and the sleep journal stay readable by every account that runs the app (owner:
   agreed, 2026-12-18).
6. **A second account's first run does not overwrite the Mac's settings** (owner, 2026-12-18).
7. **Uninstalling from one session closes the app in every other session first** (owner,
   2026-12-18).

## Non-goals

- ClamStop Lite: no daemon, one app per session; unchanged.
- Discussion 145 (end Stay Awake when another person logs in): left to its vote.
- Accounts that never run Sleep Steward: no hooks are written into their home folders. The daemon
  does not write other people's files.
- Per-account settings: rejected, everything is common.

## Anti-goals (a failure even if it works)

- Two apps undoing each other, at every poll or on each switch.
- Sleep Steward going inactive while an app still runs somewhere.
- A stuck app of one session making the Mac stay awake for ever (the watchdog still protects).
- A background session changing what the console session's screens report (external display).

## Approaches

- **A (chosen): follow every app.** The daemon keeps a set of connected apps (pid, user) and stays
  active while the set is not empty. `mayControl` = root, console user, or any user with a
  connected app.
- B: keep one followed app and accept agent events from every account. It is smaller, but
  Sleep Steward still goes inactive when the followed app ends while another runs. This goes
  against "everything is common". Rejected.
- C: per-session daemons or per-account settings. Rejected: there is one root daemon and
  `pmset` is machine-wide.

## Design

### Daemon: the set of apps (`AppSessions`, new, in `SleepStewardShared`, tested)

A value type with no system calls, so that it can be tested:

- `connect(pid:user:) -> Bool`: adds the app, and returns true when the pid is new.
- `ended(pid:)`: removes it.
- `pids`, `users`, `isEmpty`.
- `mayControl(caller:consoleUser:) -> Bool`: true for `caller == 0`, the console user, or a user
  in `users`.
- Who may join the set (owner, 2026-12-18): any Sleep Steward app that passes the XPC code-signing
  check, whatever its account. Without this, a daemon restart (update, crash) empties the set and a
  background app could never join again. So any logged-in account that runs the app controls
  Sleep Steward. It replaces `CallerPolicy.mayControl(caller:consoleUser:appUser:)`, and
  `CallerPolicy` keeps the rule in words.

`DaemonService` holds one `DispatchSourceProcess` per pid, in place of the single `appWatcher`:

- **Connect**:
  - a new pid starts its watcher and journals or logs its launch (below);
  - `setAppRunning(true)` when the set was empty;
  - `restartIfUpdated()` runs on every new pid, as today.
- **Exit**:
  - the pid leaves the set;
  - when the set becomes empty: `.appQuit` in the journal, then `setAppRunning(false)`, as today;
  - otherwise only a log line ("app process N of user U ended, M left").
- **"Unexpected" quit** (`appQuitting`): it becomes a set of pids that announced their quit, so
  each app's quit is judged on its own pid.

### Heartbeat and watchdog

- `appHeartbeat(pid:)` counts for any pid in the set. Today it counts only for `appPID`.
- The watchdog stays one for all apps. Sleep Steward counts as responding while any app reports.
  Builder's call to keep: a stuck app beside a healthy one does not hold the Mac awake, since the
  healthy one decides.

### What the apps report

- `externalDisplayChanged` and app journal events about screens and lock are taken only from the
  console user's apps. A background session sees no real screens.
- When no app of the console user runs, the last value stays.
- At the login window, the console user is nil, so nothing changes.

### Journal

- Readable by any account with an app in the set, as well as root and the console user (owner,
  2026-12-18). Today only the console user and the followed app's user may read it.

- "Sleep Steward launched" (`appLaunched`) is journaled when the set goes from empty to one app,
  and also for a new version (the update detail, as today).
- "Sleep Steward quit" is journaled when the set becomes empty.
- Other apps coming and going only go to the log.
- `JournalState.appPID` keeps its meaning: the pid journaled as launched.

### Agents and other callers

- `agentEvent`, `appEvent`, `sleepNow`, `setSettings` and the other controls use the new
  `mayControl`. A background account whose app runs is allowed.
- An account without a running app, and not at the screen, is still refused, as today. Its
  agents' hooks exist only if it ran the app before.
- `appsPreventingIdleSleep(except:)` leaves out every app pid of the set, not only one.

### App: hooks follow the common switch both ways

- `refreshAgentHooks` already installs missing hooks while the switch is on, every 20 s and on
  some events.
- New: when the switch is off and some of this account's hooks are installed, remove them
  (`setAgentHooks(installed: false, automatic: true)`), under the same guards
  (`mayChangeAgentHooksAlone`, not during the welcome or uninstall).
- So turning the switch off in one account removes the hooks of each other account the next time
  its app checks.

### App Nap (already handled)

- macOS may slow down an app with no visible window (App Nap), so a slowed app would miss its
  heartbeats. `AppModel.beat()` already holds a `ProcessInfo.beginActivity` (idle system sleep
  allowed) while the status says Sleep Steward keeps the Mac awake. The status is common, so every
  app, in every session, holds it while any agent or watched app works. No change.
- It is also needed in the session at the screen: a menu bar app with no window open can be
  slowed down there too.

### Agent hook removal guard (builder's call)

- An app removes its account's hooks only after the daemon status answered with the switch off,
  and no `requestedKeepAwakeForAgents` is pending.
- Never while the daemon is unreachable (update in progress, takeover, crash): the app does not
  know the switch then, and keeps the hooks.

### First run in a second account (owner, 2026-12-18)

- When the Mac already has settings (the daemon has saved settings), the welcome skips its
  settings questions. It keeps the greeting and the background service approval.
- On a Mac without saved settings, the welcome is unchanged.

### Uninstall with apps open in other sessions (owner, 2026-12-18)

- Before the current uninstall steps, the app asks the daemon to close every other app of the set
  (new XPC control method, behind `XPCServer.control`).
- The daemon marks those apps as closing; each one sees it at its next status read, removes its
  own account's agent hooks (their command would point to a deleted app), then quits. Their quits
  are announced, so the journal shows no unexpected quit.
- The daemon waits until they left the set, with a time limit (proposed 10 s). It then ends the
  remaining ones (`SIGTERM`) and replies. The uninstall then goes on as today.
- The confirmation says, translated, that Sleep Steward will also close in the other sessions.
- An older daemon without the method (during takeover): the uninstall goes on as today.
- Reset (builder's call): it does not close other apps. They read the reset common settings at
  their next status read.

### Status (unchanged)

- Every account's app reads the whole status, as the owner agreed.
- The status does not say which account owns what: it never named accounts, and it will not.

## Constraints

- Daemon code is shared (`SleepStewardShared`) or in `SleepStewardDaemon`. Changing it changes
  the daemon, so the daemon takeover runs on update (`docs/updates.md`).
- XPC methods stay behind `XPCServer.control`. The protocol gains only the close-other-apps
  method; an app facing an older daemon works without it.
- `scripts/test.sh` only.
- New logic is tested first, under strict TDD.
- Docs updated in the same pull request:
  - `docs/architecture.md`: XPC and `CallerPolicy`, the watchdog;
  - `docs/macos-behavior.md`, if a fast user switching fact is seen;
  - the test plans: a two-account manual section.
- English in the repository, inclusive wording.

## Left to the builder

- Names and the exact split between `AppSessions` and `DaemonService`.
- Log wording.
- Whether `status()` needs any field for the number of apps. Proposed: no. It needs the "closing"
  flag (or an equivalent the apps read) for the uninstall.
- How the app knows "the Mac already has settings" (proposed: the daemon reports whether its
  settings file exists).
- Other accounts' apps keep running the old code after a Sparkle update until they restart
  (accepted, noted in `docs/updates.md`).
- Screen data when the console account has no app: the last value stays (accepted).

## Checks only the owner can run

On a Mac with two accounts and fast user switching:
1. Account A runs Sleep Steward and an agent turn. Switch to B, which also runs Sleep Steward. The
   agent keeps the Mac awake, and the journal shows no "quit" or "launched".
2. B logs out: Sleep Steward stays active for A.
3. A turns off "Stay awake while AI agents work". When B's app next checks (20 s), B's hooks are
   removed.
4. B logs in for the first time with Sleep Steward: the welcome asks no settings question, and A's
   settings are unchanged.
5. With both apps open, A uninstalls: B's app closes, B's hooks are gone, then the uninstall ends
   as usual.
