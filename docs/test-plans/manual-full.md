# Manual tests: Sleep Steward (full edition)

> **Run only what changed** since the last passing run on this machine, with the area-to-step
> map in [README.md](README.md#run-only-what-changed). "Every release candidate" below means: the
> steps its changes touch, not the whole plan again. Last run of each step:
> [manual-runs.md](manual-runs.md).

What screenshots ([full.md](full.md)) and unit tests cannot check: the lid, sleep, hibernation,
the background service, notifications, installs and updates. Built to take little of the
tester's time: the assistant (the coding agent running the test with the tester) does everything
that needs no hands, and each physical step checks several things at once. Do one step at a time;
after each, the assistant reads the evidence and says pass or fail.

- **Core run** (every release candidate, about 15 minutes of the tester's time): part A, then
  part B steps 1 to 6.
- **Extra modules** (part C): only when the area changed since the last run.

Before starting, the assistant installs the build (`docs/dev-workflow.md`, "Installing a new build on this Mac")
and, to keep waits short, sets the hibernation delay to "Immediately" for step 5 only, then restores
the person's settings at the end.

## Evidence the assistant reads after each step

```bash
pmset -g log | grep -E "Entering Sleep|Wake from|DarkWake" | tail -4
```

```bash
/usr/bin/log show --last 10m --predicate 'subsystem == "io.github.chanoj.sleepsteward"' --style compact
```

```bash
pmset -g
```

```bash
pmset -g sched
```

End of every run: `hibernatemode` back to the value noted before the install (3, or the person's own
choice such as 25 on the Mac mini), `SleepDisabled 0`, no Sleep Steward wake in `pmset -g sched`,
the person's settings back.

## A. The assistant alone (no hands)

- Signed build: `spctl -a -vv` says "Notarized Developer ID"; `codesign --verify --strict --deep`.
- `launchctl print system/io.github.chanoj.sleepsteward.daemon`: running; the log has the app
  connected and the daemon's version equal to the app's.
- Diagnostics report (`--export-diagnostics`, installed copy): every health line OK or explained.
- Agent hooks: the hook command is in the settings file of each installed agent
  (`AgentHookTarget.all`), symbolic links kept, no backup left after a removal.
- Watchdog: during step 3, `kill -STOP` the app; the daemon requests sleep within about 30 s; then
  `kill -CONT`.

## B. Core run (the tester's hands)

Start with the power adapter and the external screen plugged in, "Sleep, even with a screen
plugged in" chosen, and some audio playing (Music).

1. **Lid with screen and adapter.** Close the lid 30 s, then open it.
   Checks: sleep requested and taken, audio paused before sleep (and still playing
   while an agent or a session keeps the closed Mac awake), screen locked on wake (Lock Screen settings
   "Require password..." set to "Immediately"), one wake, no second sleep, journal lines.
2. **Stay Awake.** Menu > Stay Awake > For 15 minutes; close the lid 30 s, then open it; then
   menu > Turn Off Stay Awake.
   Checks: stays awake, built-in screen dark with the lid closed and its brightness back on open,
   session ended, menu header and icon follow.
3. **Unplug everything.** Unplug the screen and the adapter. Ask an AI agent with its hooks
   installed (e.g. Mistral Vibe) for a task of a few minutes; close the lid while it works
   for 60 s, then open it.
   Checks: stays awake on battery for the agent (`disablesleep 1` set before the lid closed),
   watchdog (part A), sleeps about 90 s after the task ends.
4. **Keyboard.** From another app: ⌃⌘S (Sleep Now), wake with a key; then ⇧⌃⌘S (Hibernate Now,
   confirm).
   Checks: both shortcuts, the confirmation, "Wake from Hibernate", `hibernatemode 3` afterwards.
   Journal: the Sleep Now wake says "resumed from memory", the Hibernate Now wake "resumed from
   disk"; "Hibernate Now requested" is dated when the confirmation opened (changed 2026-12-08: a
   first ⇧⌃⌘S cancelled shows "requested" then "Hibernation cancelled"). After each wake the assistant also reads `IOHibernateState` (2 after a wake from disk, but
   also 2 after one from memory on the Mac mini in mode 25, 2026-12-17: it does not tell them apart there):
   `ioreg -r -n IOPMrootDomain -l -d1 | grep -E "IOHibernateState|IOPMSystemSleepType"`
5. **Lid hibernation.** With the delay set to "Immediately" by the assistant: close the lid 60 s,
   open.
   Checks: hibernates (not only sleeps), no scheduled wake left.
6. **Notifications and menu bar.** The assistant starts a 15-minute Stay Awake session (10 minutes
   or less get no reminder); when the reminder arrives, click "+30 min". Look at the menu bar icon
   once. The reminder plays a sound.
   Checks: reminder and "+30 min" (a new session), icon drawn correctly (`screencapture` from a
   shell is black, so this one is by eye).

## C. Extra modules (only when the area changed)

- **"Do what macOS does" with work** (`SleepPolicy` or the lid action changed; portable only). General
  set to "Do what macOS does" by the assistant, no screen plugged in; the assistant simulates a
  working agent; close the lid 1 min, then the assistant ends the agent; wait 1 min, open.
  Checks: the Mac stayed awake while the agent worked, then slept (journal); Settings shows the
  agents switch, Rules and the battery section enabled.

- **Hibernation with the lid open** (`PowerController` sleep, wake or deadline changed; portable
  only). Lid open, Hibernate on "Immediately" (60 s with the lid open), no agent working in any
  session, the assistant's included (its turn over for 2 min): work in a dark wake puts the
  hibernation off. ⌃⌘S, touch nothing for 3 min, then wake it with a key. Again with "After 5
  minutes", but wake it with a key after 1 min (Wi-Fi off, so that no agent resumes in a dark wake).
  Checks: the first sleep hibernates ("resumed from disk"; whether the screen lit at the scheduled
  wake is by eye), the second does not and leaves no scheduled wake; `hibernatemode` as noted.

- **Windows over a full-screen app** (`Windows.swift` changed). Put another app in full screen,
  then open Settings from the menu: macOS moves to a desktop Space and shows the window there.
  Back in the full-screen app, the window is not in front of it. Same for the Sleep Journal and
  "What Keeps My Mac Awake?"; then, out of full screen, Settings opens in front of the app in use.
- **External disks and Hibernate Now** (`ExternalDisks`, `HibernateConfirm`, `DiskMount` changed;
  an external disk plugged in). Hibernate Now: the alert lists the disk, unmounted, then counts
  down (a click in the window, outside the buttons, pauses it, another resumes it); after wake
  Sleep Steward has mounted it again and macOS shows no "Disk Not Ejected Properly". That alert
  proves something only after a power cut: without one the disk keeps its power through the
  hibernation. On a desktop Mac, cut the power once the power light is off (in `hibernatemode`
  25 it takes more than 20 s: the image is being written), then plug it back and wake it.
  Again with a file of the disk open in an app: the app is named, "Hibernate" stays off until it
  quits; Cancel mounts the other disks again at once.
  With an encrypted disk whose password is saved in the keychain: after wake (and after Cancel),
  macOS asks for the login password naming Sleep Steward; note the dialog's text and how many come.
  "Always Allow": the disk is unlocked and mounted; next time, no dialog. Deny: a notification
  at once, which opens Disk Utility. Afterwards, remove Sleep Steward from the item's access list in
  Keychain Access if the person wants.

- **Install and approval** (daemon changed, ad-hoc builds): the switch in System Settings >
  General > Login Items & Extensions; icon not crossed out within about 5 s. Settings >
  Diagnostics > Reinstall Background Service (shown when the service needs it): same.
- **Update** (Sparkle or daemon takeover changed): install the previous signed release, menu >
  Check for Updates…, install; the old daemon exits ("a new daemon build is installed") and the
  new one starts without a switch.
- **Safety guards** (policy or guards changed): the assistant sets "Longest time" low and "Sleep
  when the power adapter is unplugged"; one lid-closed session on the adapter, then unplug: ends and
  sleeps. Battery warning near the floor: "Don't Sleep" keeps the Mac awake.
- **Rules** (rules changed): an external-screen rule applies about 5 s after plugging the screen
  ("Applies now"); turning the rule off stops it.
- **Watched apps** (changed): a busy app keeps the Mac awake, an idle one lets it sleep after 90 s.
  GPU (Apple silicon; changed 2026-12-08): watch Ollama, generate with the lid closed and no
  agent: the Mac stays awake ("Working now"), and sleeps about 90 s after the last request. The
  assistant checks the log line `Ollama: working (GPU … %)`.
- **Codex hooks** (Codex hooks, agent tracking or the Codex row changed; the ChatGPT app, free
  plan, in its Codex section, on an empty test folder). The assistant reads the log lines
  `agent codex session …` after each step.
  1. Settings > Stay Awake: turn "Stay awake while AI agents work" off, then on. The Codex row shows the Codex icon
     and an orange warning sign.
  2. Ask `Answer only: done`: no `agent codex` line, the sign stays (untrusted hooks are skipped).
  3. ChatGPT > Settings > Hooks: **Trust** each hook whose command contains `Sleep Steward`.
  4. Ask `Run the shell command "sleep 30", then answer only: done`: "turn started", "turn ended,
     grace period", then "done" about 90 s later; the sign is gone.
  5. Same with `sleep 60`, and click the stop button after 15 s: "turn ended, grace period" at
     once (`Interrupt`).
  6. Within 90 s, quit ChatGPT completely (⌘Q can leave it in the background): "session ended".

  No record of a run ([manual-runs.md](manual-runs.md)). Seen on 2026-12-01 (ChatGPT 26.1120) with a test hook:
  untrusted hooks skipped, trust, and the events of steps 4 to 6. Never run with Sleep Steward's own
  hook; no subagent could be started.
- **Mistral Vibe hooks** (Vibe hooks, agent tracking or process matching changed; Vibe 3.1.3 or
  later, free plan, on an empty test folder). The assistant reads the log lines
  `agent vibe session …`.
  1. Settings > Stay Awake: turn "Stay awake while AI agents work" on. `~/.vibe/hooks.toml` ends with Sleep Steward's block; Vibe
     starts without a hook warning.
  2. Ask `Run the shell command "sleep 30", then answer only: done`: "turn started", "turn ended,
     grace period", then "done" about 90 s later. The assistant checks that the daemon found the
     process (`disablesleep 1` while it runs, no "process gone").
  3. Delegate the same command to a subagent: a second session starts and ends.
  4. Same with `sleep 60`, Esc after 15 s: no line; the session stays until the idle timeout.
  5. `/exit`: "session ended" (or "process gone" for a session left by Esc).
  6. Turn the switch off: the block is gone, the rest of the file unchanged, no backup left.

  No record of a run ([manual-runs.md](manual-runs.md)). Seen on 2026-12-01 (Vibe 3.1.5) with a test hook: the
  events of steps 2 to 5; Vibe's own loader accepts Sleep Steward's block. Never run with Sleep Steward's
  installed hook.
- **Kiro CLI hooks** (Kiro hooks, agent tracking or process matching changed; Kiro CLI 3, free
  plan, `kiro-cli --v3` in an empty test folder). The assistant reads the log lines
  `agent kiro session …`.
  1. Settings > Stay Awake: turn "Stay awake while AI agents work" on:
     `~/.kiro/hooks/sleepsteward.json` exists.
  2. Ask `Run the shell command "sleep 30", then answer only: done`: "turn started", "turn ended,
     grace period", then "done" about 90 s later; `disablesleep 1` while it runs, no "process gone".
  3. Delegate the same command to a subagent: one session only.
  4. Same with `sleep 60`, Esc after 15 s: no line; the session stays until the idle timeout.
  5. `/quit`: "session ended".
  6. Rename `/Applications/SleepSteward.app` while Kiro runs: a prompt still goes through (the hook
     fails silently). Rename it back.
  7. Turn the switch off: the file is gone.

  No record of a run ([manual-runs.md](manual-runs.md)). Seen on 2026-12-01 (Kiro CLI 3.8.0) with a test hook: the
  events of steps 2 to 5. Never run with Sleep Steward's own hook; step 6 never run.
- **Hooks around a Homebrew removal** (`AgentHookSuspension`, `Main.swift` or the cask changed;
  installed copy, hooks of at least one agent). The assistant does it all; the app restarts, which
  ends a Stay Awake session.
  1. Quit Sleep Steward, then run `/Applications/SleepSteward.app/Contents/MacOS/SleepSteward
     --suspend-agent-hooks`: it ends at once with status 0, shows nothing, no hook command left in
     the agents' files, no backup left, other settings unchanged.
  2. Open Sleep Steward: the hooks are back, the Codex row shows its warning, the menu bar icon is there.
  3. With the cask: `brew reinstall --cask sleep-steward` leaves the hooks installed once the app runs;
     `brew uninstall --cask sleep-steward` leaves none.

  Last run: `brew reinstall` only, on 1.1.0 (146), 2026-12-06; `brew uninstall` never run
  ([manual-runs.md](manual-runs.md)).
- **Accounts** (XPC callers changed): a second account (fast user switching) that runs Sleep
  Steward reads the status and can change the settings, shared by every account
  (`AppSessions.mayControl`: root, the console user or a user whose app runs; any other caller
  only reads the status). The whole scenario is "Several accounts" below.
- **Another app keeps the Mac awake** (badge or header changed): the assistant runs
  `caffeinate -i -t 60`; within 5 s the icon shows the raised hand (pulsing if the animation is
  on) and the menu header says "Kept awake by caffeinate"; both go within 5 s after it ends.
- **Menu bar icon hidden** (changed): turn "Show in the menu bar" off, open the app again from
  Applications: the settings open.
- **Open at login and language** (changed): restart the Mac; change the language in the App tab,
  then "Restart Sleep Steward".
- **Uninstall** (uninstall or defaults changed): Settings > App > Uninstall…; the
  assistant checks `hibernatemode` as before the install, no scheduled wake, `disablesleep 0`, hooks
  removed, service gone, SleepSteward.app in the Trash (macOS may ask for Touch ID or the
  password; if the move fails, the app is shown in the Finder instead); then reinstalls.
  With the service stopped first (`sudo launchctl bootout system/io.github.chanoj.sleepsteward.daemon`),
  Uninstall… stops on the alert "Sleep Steward could not restore the sleep settings";
  Copy Command puts the `--restore-defaults` command on the clipboard; Uninstall Anyway leaves the
  clipboard unchanged and shows the app in the Finder instead of moving it to the Trash (the
  command runs from inside the app). With a daemon that never started (no
  `/Library/Application Support/SleepSteward`), uninstall shows no alert and moves the app to the
  Trash.
- **Several accounts** (`AppSessions`, `DaemonService` app set, `AgentHookSync`, `WelcomeView`
  shared screen, `closeOtherApps` changed): on a Mac with two accounts A and B and fast user
  switching.
  1. A runs Sleep Steward and an agent turn. Switch to B, which also runs Sleep Steward. The
     assistant checks the daemon log (two apps connected) and that the agent keeps the Mac awake;
     the journal shows no "quit" or "launched".
  2. B logs out: Sleep Steward stays active for A (daemon log: "1 left").
  3. A turns off "Stay awake while AI agents work". Within 30 s of B's app next running, B's
     hooks are removed (the assistant reads B's agent settings files; 26 s on the Mac mini,
     2026-12-20). A's journal gets no "External screen connected" line for the switches.
  4. B's first launch of Sleep Steward: the welcome shows "Sleep Steward is already set up on this
     Mac", and A's settings are unchanged.
  5. With both apps open, A uninstalls: the confirmation says, after ⚠️, that Sleep Steward is
     also open for another account; the App tab shows "Uninstalling…"; B's app closes, B's hooks,
     login item and preferences file are gone (check the file 30 s after B's app quit: cfprefsd may write it back), then the uninstall ends as usual. With B logged
     out instead, B's preferences file is gone too.
  6. Reinstall right after: the welcome counts no approval screen ("Step 1 of 1" on a desktop
     Mac, with Done; on a portable Mac "Step 1 of 2", then the hibernation screen).
- **Old copy in the Trash** (registration changed): with an older SleepSteward.app in the Trash,
  install a fresh copy; while the service does not start, the approval screen shows "1. Remove the old copy"
  (the note asking for Control-click or right-click, Delete Immediately, and Show in Trash) then
  "2. Turn on Sleep Steward" (the System Settings instructions, the picture, Open System
  Settings), and Settings > Diagnostics the same steps under the approval row. With two copies in
  the Trash, Show in Trash selects both. Once they are deleted in the Finder, step 1 goes when the
  app becomes active again, and the service starts after approval (or by itself within a minute
  where the copy blocked it). Preview: `--preview-approval --old-copy-in-trash`.
- **Welcome and hooks** (welcome or hooks changed): on a fresh install, until Done on the last
  welcome screen, `~/.claude/settings.json` gets no Sleep Steward hook.
- **Sleep journal sources** (journal changed): with the journal window open after each action,
  check its line: plug and unplug the adapter; lock and unlock the screen; let the screens turn
  off; plug in an external screen; mount, eject and unplug an external disk, then pull one out
  while mounted ("Disk removed without being ejected", not seen yet); `sudo pmset -a hibernatemode
  0` then back ("Hibernation mode changed", from 3 to 0); quit Sleep Steward from its menu ("Sleep Steward
  quit") and with `kill -9` ("Sleep Steward stopped unexpectedly"); restart the Mac ("Mac shut down or
  restarted", "Mac started up"); after a lid-close sleep of a few minutes, the wake line says
  "resumed from memory" and, after a hibernation, "resumed from disk". Changed 2026-12-08: the
  assistant compares the screen times with `pmset -g log` (same second); after a sleep, wake
  with the power button and unlock with Touch ID: "Woke up" comes before "Session unlocked".
- **Sleep report without notifications** (sleep report or notifications changed): with Sleep
  Steward's notifications off in System Settings, choose a delay in "Sleep report": it stays on
  "Never" and the alert "Notifications are turned off" opens. "Open Notification Settings…",
  allow the notifications, come back: the picker shows the delay chosen. With "Cancel" instead, it
  stays on "Never".
- **Former "Lock the screen when your Mac sleeps" users** (`FormerLockMigration` changed, or the
  update from 2.0.x to 2.1.0; the switch was on: `defaults read io.github.chanoj.sleepsteward
  lockBeforeSleep` prints `1`). With Lock Screen settings "Require password..." at "Never" or
  longer than a minute, the first launch of the new build posts one notification ("Your Mac no
  longer locks on its own when it sleeps"; a click opens Lock Screen settings); at "Immediately"
  or up to a minute, none. The key is then gone, and the next launch posts nothing. Settings >
  Safety: "Require password after screen sleep" shows the same value as Lock Screen settings
  ("Never" when off).
- **VoiceOver** (layout changed): `--dump-accessibility` (`docs/dev-workflow.md`) read by the assistant; by ear
  only if the dump looks wrong.

## D. Intel desktop Mac (before a final release with daemon or power changes)

On the Mac mini 2018 (Intel, no lid, no battery, macOS 15), with an external disk plugged in.
Last run of each step: [manual-runs.md](manual-runs.md), D1 to D8. Note `pmset -g` first: a desktop's default `hibernatemode` may not be 3.

1. Install the DMG, approve the background service; health check clean, `pmset -g` unchanged.
2. Settings and menu: nothing broken without a lid or a battery; note the options that make no
   sense there.
3. Stay Awake for 15 minutes, then turn it off; the reminder plays a sound.
4. Sleep Now (⌃⌘S): the Mac sleeps and wakes with a key; the screen is locked if Lock Screen settings ask for it. Wake it
   with a key: a first mouse click may only start a dark wake (nothing visible), a second one
   wakes it.
5. Hibernate Now (⇧⌃⌘S): the disk is unmounted, the Mac hibernates; wait until the power light
   is off (more than 20 s in mode 25: the image is being written), cut the power, plug it back,
   wake it: the disk is back with no "Disk Not Ejected Properly" alert (without the power cut
   that alert proves nothing), `hibernatemode` as before.
6. One AI agent with its hook, or `--simulate-agent`: no idle sleep while it works.
7. Sleep journal: the disk lines of step 5, "Mac started up" after a
   restart. Wake from memory or disk: `pmset -g log` says "Wake from Standby" both ways here, so
   the journal says neither. After a wake from memory (step 4) and one from disk (step 5, power
   cut), the assistant looks for another source that tells them apart, reading each time:
   `ioreg -r -n IOPMrootDomain -l -d1 | grep -E "IOHibernateState|IOPMSystemSleepType|Last Sleep Reason"`
   and the `HibernateStats` and `Wake` lines of `pmset -g log`. If one differs reliably, use it
   in `PowerLog` (or the daemon) so that the journal says it as on the MacBook.
   Causes: "Went to sleep" says "Apple menu" after Apple menu > Sleep, "Asked by
   Sleep Steward" after step 4 (with "Sleep Now requested in Sleep Steward" just before), "Inactivity"
   after the idle delay; its time is that of `pmset -g log`'s "Entering Sleep state" line, not of
   the screens turning off. "Woke up" says "Keyboard, mouse or trackpad" for a key or a click
   (two clicks: "woke briefly 1 time" too), "Power button" for the power button.
8. Uninstall…: `pmset -g` as noted before the install (not only `hibernatemode 3`), no
   scheduled wake, service gone.

