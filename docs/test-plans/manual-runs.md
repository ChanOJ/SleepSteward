# Manual test runs

Which manual step last ran on which machine, on which build, and what came out. The steps are in
[manual-full.md](manual-full.md), [manual-desktop-mac-mini.md](manual-desktop-mac-mini.md) and
[manual-lite.md](manual-lite.md); the screenshot plans (`full.md`, `lite.md`) are not recorded here.

## Rules

- **A run updates its line in the same pull request**: replace the build, date and result; the older
  record stays in git. What the run showed goes under [Run notes](#run-notes), a fact about macOS in
  [../macos-behavior.md](../macos-behavior.md), work left in `TODO.md`.
- **A step is run again only when a change touches its area since the build recorded**: list the
  changes with `git diff --stat <tag or commit>..origin/main -- Sources scripts`, then use the
  area-to-step map in [README.md](README.md#run-only-what-changed).
- **Never write a pass that nobody saw.** A run that covered part of a step is "partly", and the note
  says which part. "No record" means that nothing was written down, not that the step fails; ask the
  owner before planning it.
- A new step in a plan gets its line here in the same pull request.

Results: **passed**, **partly** (the rest has no record), **failed** (no run since), **no
record**, `-` (does not apply to that Mac). Each cell reads: result, build, date.

Builds: `2.1.0-rc.2 (286)` is the tag `v2.1.0-rc.2`, build number 286 (the number of
commits). "dev #25" is a local development build of that pull request. `2.0.0-adhoc.N` builds were
never tagged (2026-12-08, pull requests #176 to #185). Versions before 2.0.0 were named ClamStop.

Machines ([../testing.md](../testing.md#test-machines)): **MacBook** = MacBook Pro M5 Pro, macOS 27;
**Mac mini** = Mac mini 2018, Intel, macOS 15, `hibernatemode` 25.

## Sleep Steward, full edition ([manual-full.md](manual-full.md))

| Step | MacBook | Mac mini | Note |
|---|---|---|---|
| A. Signed build | passed, 2.1.1-rc.2 (308), 2026-12-25 | no record | Downloaded DMG and app (`docs/signing.md`) |
| A. Daemon running, same version | passed, 2.1.1-rc.2 (308), 2026-12-25 | partly, 2.1.0-rc.1 (280), 2026-12-20 | Mac mini: takeover by the new daemon seen; version comparison not recorded |
| A. Diagnostics report | passed, 2.1.1-rc.2 (308), 2026-12-25 | see desktop plan, 3.3 | Exported from the installed copy, every health check OK |
| A. Agent hooks in each file | partly, 1.1.0 (146), 2026-12-06 | see desktop plan, 3b | Hooks put back after `brew reinstall`; links and backups not recorded |
| A. Watchdog | passed, dev #28, 2026-11-28 | no record | Let go after 35 s; lid closed, sleep asked after about 37 s |
| B1. Lid with screen and adapter | partly, 2.1.1-rc.2 (308), 2026-12-30 | - | Sleep, lock, one wake, journal; no audio playing; music pause: 2.0.1-rc.1, 2026-12-10, without a real sleep |
| B2. Stay Awake | partly, dev #25, 2026-11-28 | - | Built-in screen dark, then back on open; sessions and Turn Off: dev #15 |
| B3. Unplug everything | partly, 2.1.1 ad-hoc (298), 2026-12-24 | - | On the adapter: awake for the agent, asleep about 100 s after; on battery: no record |
| B4. Keyboard | partly, 2.1.0-rc.2 (286), 2026-12-20 | see D4, D5 | Sleep Now by a custom shortcut; Hibernate Now failed on 1.1.0-rc.2 (#151), no full run recorded since |
| B5. Lid hibernation | partly, 2.1.1 ad-hoc (303), 2026-12-24 | - | "Immediately", on battery; with a 60 min delay: 2.0.1-rc.3 (229), 2026-12-12 |
| B6. Notifications and menu bar | partly, dev #55, 2026-11-28 | no record | Reminder tried and accepted; its sound came later (#125), no record |
| C. "Do what macOS does" with work | passed, 2.1.1 ad-hoc (298), 2026-12-24 | - | |
| C. Hibernation with the lid open | passed, 2.1.1 ad-hoc (303), 2026-12-24 | - | Screen at the scheduled wake: on for about 1 s in the power log, not seen by eye |
| C. Windows over a full-screen app | partly, dev #256, 2026-12-13 | no record | Settings only; Sleep Journal and "What Keeps My Mac Awake?" left |
| C. External disks and Hibernate Now | failed, 1.1.0-rc.2 (130), 2026-12-04 | partly, 2.0.2-rc.4 (264), 2026-12-17 | MacBook: the app aborted, fixed in #151. Mac mini: encrypted disk, no "Disk Not Ejected Properly"; disk in use, Cancel and Deny not recorded |
| C. Install and approval | partly, 2.1.1-rc.1 (305), 2026-12-24 | see desktop plan, 1 | Service running about 5 s after the approval; Reinstall Background Service button not recorded |
| C. Update | passed, 2.0.1 (230), 2026-12-12 | partly, 2.1.0-rc.1 (280), 2026-12-20 | MacBook: by Sparkle, same daemon; takeover by DMG: 2.1.0-rc.2 (286). Mac mini: by DMG with takeover; by Sparkle: no record |
| C. Safety guards | partly, 2.1.1-rc.2 (308), 2026-12-30 | - | Heat guard, simulated level, "Do what macOS does" with screen and adapter; the time limit itself, the unplug guard and the battery warning: no record |
| C. Rules | partly, dev #22, 2026-11-27 | - | Screen, adapter and time window; "Applies now" and turning off not recorded |
| C. Watched apps | partly, 2.0.2-rc.5 (269), 2026-12-18 | no record | Ollama, lid open; lid closed: dev #23 (HandBrake); GPU as the reason never seen |
| C. Codex hooks | no record | no record | Test hook only, 2026-12-01 |
| C. Mistral Vibe hooks | no record | no record | Test hook only, 2026-12-01 (steps 2 to 5) |
| C. Kiro CLI hooks | no record | no record | Test hook only, 2026-12-01 (steps 2 to 5) |
| C. Hooks around a Homebrew removal | partly, 1.1.0 (146), 2026-12-06 | no record | `brew reinstall` only; `brew uninstall` never run |
| C. Accounts | no record | no record | |
| C. Another app keeps the Mac awake | partly, 2.0.0-adhoc.6 or 7, 2026-12-08 | passed, 2.0.1-rc.1 (223), 2026-12-10 | MacBook: no app shows the hand all the time |
| C. Menu bar icon hidden | no record | no record | |
| C. Open at login and language | no record | no record | |
| C. Uninstall | partly, 2.0.0 build before rc.1, 2026-12-09 | passed, 2.1.0-rc.1 (280), 2026-12-20 | Service stopped first: only the alert seen, Mac mini, 2.0.0-adhoc.6 |
| C. Several accounts | no record | passed, 2.1.0-rc.3 (287), 2026-12-21 | Step 5 on rc.3, the others on 2.1.0-rc.2 (286), 2026-12-20 |
| C. Old copy in the Trash | partly, 2.0.0-rc.2 (181), 2026-12-09 | no record | Delete Immediately, then the step left; the note was reworded since (#198) |
| C. Welcome and hooks | passed, 2.0.0 build before rc.1, 2026-12-09 | no record | |
| C. Sleep journal sources | partly, 2.0.1-rc.3 (229), 2026-12-12 | partly, 2.1.0-rc.1 (280), 2026-12-20 | MacBook: screens, unlock, power button, from disk. Mac mini: `hibernatemode` changed by hand. Disks, crash and restart: no record |
| C. Sleep report without notifications | no record | no record | |
| C. Former lock users | partly, 2.1.0-rc.2 (286), 2026-12-20 | no record | The row shows macOS's value; the notification has no record |
| C. VoiceOver | passed, dev #30, 2026-11-28 | no record | |
| D1. Install | - | passed, 2.1.0-rc.1 (280), 2026-12-20 | Update by DMG |
| D2. Settings and menu | - | partly, 2.1.0-rc.1 (280), 2026-12-20 | About and the App tab not run |
| D3. Stay Awake | - | partly, 2.0.0-adhoc.3, 2026-12-08 | Session on and off (desktop plan, 4); reminder and its sound: no record |
| D4. Sleep Now | - | passed, 2.1.0-rc.1 (280), 2026-12-20 | Screen lock: 2.0.1-rc.1 (223), with the switch removed in 2.1.0 |
| D5. Hibernate Now | - | partly, 2.1.0-rc.1 (280), 2026-12-20 | With the disk: 2.0.2-rc.4 (264); a power cut during Hibernate Now with the disk: no record |
| D6. AI agent, no idle sleep | - | partly, 2.0.2-rc.4 (264), 2026-12-17 | Hook reply only |
| D7. Sleep journal | - | partly, 2.0.1-rc.1 (223), 2026-12-11 | "Hibernated", power button; disk lines and "Mac started up": no record |
| D8. Uninstall | - | passed, 2.1.0-rc.1 (280), 2026-12-20 | |

## Sleep Steward on a desktop ([manual-desktop-mac-mini.md](manual-desktop-mac-mini.md))

Mac mini only.

| Step | Last run | Note |
|---|---|---|
| 1. Install the build | passed, 2.1.0-rc.1 (280), 2026-12-20 | Over 2.0.2-rc.4, by DMG; the signature check (1.2) is not in the record |
| 2. First run (welcome) | passed, 2.1.0-rc.1 (280), 2026-12-20 | "Step 1 of 1" |
| 3.1 "What keeps my Mac awake?" | passed, 2.1.0-rc.1 (280), 2026-12-20 | |
| 3.2 Sleep report | partly, 2.1.0-rc.1 (280), 2026-12-20 | Rounding fixed after it (#301); the delay picker (#302) and a sleep of 24 h or more: no record |
| 3.3 Diagnostics report | passed, 2.0.1-rc.1 (223), 2026-12-10 | The record of 2.1.0-rc.1 does not name it |
| 3.4 "Hibernation mode" row | partly, 2.0.1-rc.1 (223), 2026-12-10 | Before hybrid sleep and its wording; a mode set by hand on 2.1.0-rc.1: 6b.3 |
| 3.5 Every tab and the menu | partly, 2.1.0-rc.1 (280), 2026-12-20 | About and the App tab not run |
| 3.6 Badge contrast | passed, 2.0.1-rc.1 (223), 2026-12-10 | Not run on 2.1.0-rc.1 |
| 3b. AI agents switch | passed, 2.1.0-rc.1 (280), 2026-12-20 | |
| 4. Apple menu > Sleep greyed | partly, 2.0.2-rc.4 (264), 2026-12-17 | Greyed item; the whole section: 2.0.0-adhoc.3, 2026-12-08 |
| 5. Keychain warning | passed, 2.0.0-adhoc.3, 2026-12-08 | Its trigger left desktops in 2.1.0 |
| 5b. Former lock users | no record | |
| 6.1 Sleep Now | passed, 2.1.0-rc.1 (280), 2026-12-20 | |
| 6.2 Hibernate Now, hybrid sleep off | passed, 2.1.0-rc.1 (280), 2026-12-20 | 2.0.0-rc.4 froze at the login window once (`docs/macos-behavior.md`) |
| 6.3 Sleep journal | passed, 2.0.1-rc.1 (223), 2026-12-11 | |
| 6.4 Mode and wakes after | passed, 2.0.1-rc.1 (223), 2026-12-11 | Mode 25, before hybrid sleep |
| 6b.1 Hybrid sleep on at first launch | passed, 2.1.0-rc.1 (280), 2026-12-20 | |
| 6b.2 Sleep Now with it on | passed, 2.1.0-rc.1 (280), 2026-12-20 | |
| 6b.3 Switch against a manual mode 3 | passed, 2.1.0-rc.1 (280), 2026-12-20 | |
| 6b.4 Power cut | passed, 2.1.0-rc.1 (280), 2026-12-20 | WakeTime 4.9 s |
| 7. Clean uninstall | passed, 2.1.0-rc.1 (280), 2026-12-20 | Back to the original 25; preferences gone, with two accounts: 2.1.0-rc.3 (287), 2026-12-21 |
| 8. On a portable | see the full plan | |

## Sleep Steward Lite ([manual-lite.md](manual-lite.md))

MacBook only, on local sandboxed builds. The run of build 79 had no external screen that day
(`docs/app-store-edition.md`); build 81, submitted to Apple, has no run of its own on record.

| Step | Last run | Note |
|---|---|---|
| A. The assistant alone | passed, 2.1.1 ad-hoc (314 + fix), 2026-12-30 | |
| B1. Reset | passed, 2.1.1 ad-hoc (315), 2026-12-30 | Before the wake fix |
| B2. Lid with screen and adapter | partly, 2.1.1 ad-hoc (315), 2026-12-30 | Asleep, one wake; the wake was missing from the journal. To run again with the fix |
| B3. Stay Awake | passed, 2.1.1 ad-hoc (314 + fix), 2026-12-30 | After a first sleep; failed on 315 |
| B4. Unplug the screen | passed, 2.1.1 ad-hoc (314 + fix), 2026-12-30 | Failed on 315 |
| B5. Rule | passed, 2.1.1 ad-hoc (314 + fix), 2026-12-30 | |
| B6. Diagnostics | passed, 2.1.1 ad-hoc (316), 2026-12-30 | Links: the pages answer (checked by address, not clicked) |
| C. Keyboard and menu | partly, 2.1.1 ad-hoc (314 + fix), 2026-12-30 | ⌃⌘S from another app, raised hand; menu content and light mode: no record |
| C. Notifications | partly, 2.1.1 ad-hoc (314 + fix), 2026-12-30 | Sleep report; session reminder and "+30 min": no record |
| C. Open at login | no record | |
| C. Idle (App Nap) | no record | |

## Checks outside the plans

| Check | MacBook | Mac mini |
|---|---|---|
| Idle CPU and memory ([measurements](../research/idle-cpu-memory-2026-12.md)) | passed, 2.0.2-rc.3 (248), 2026-12-15 | no record |
| Work in a dark wake, lid open | passed, 2.0.2-rc.5 (269), 2026-12-18 | no record |
| Lid closed right after Sleep Now | passed, 2.0.1-rc.3 (229), 2026-12-12 | - |
| Long idle sleep reads "Inactivity" | passed, 2.0.1-rc.2 or rc.3, by 2026-12-12 | no record |
| Sleep report times match the journal | passed, 2.0.1-rc.2 or rc.3, by 2026-12-12 | no record |
| Custom shortcut recorded and used | passed, 2.1.0-rc.2 (286), 2026-12-20 | no record |
| Menu line "On battery: stops using the battery after..." | passed, 2.1.1 ad-hoc (298), 2026-12-24 | - |
| Confirmation before quitting while awake | passed, 2.1.1 ad-hoc (303), 2026-12-24 | no record |
| "Stay Awake ended" notice | passed, dev #16, 2026-11-27 | no record |
| Menu while a command holds `disablesleep` | no record | no record |
| No removable-volume prompt after an update | no record | passed, 2.1.0-rc.1 (280), 2026-12-20 |

## Run notes

What each run showed beyond its line above, newest first.

### MacBook

- **2026-12-30, Sleep Steward Lite 2.1.1, local sandboxed builds** (315, then 314 with the wake fix),
  macOS 27.3, power adapter, the same TV; first run of the renamed edition on a real Mac:
  - 315, failed: after a first sleep, Lite took every wake for a dark wake. The journal had no
    "Woke up", and the next lid close logged "lid closed while going to sleep": the Stay Awake hold
    was dropped and "Could not stay awake with the lid closed" not written. The 1.0.0 journal of
    2026-11-29 and 30 has no wake either. Cause: `docs/macos-behavior.md`, "Lid, sleep and
    hibernation".
  - With the fix: awake 18 s with the lid closed after a first sleep, wakes journaled. Two later
    wakes read 9 at first and were completed by `didWakeNotification`.
  - Sleep report: 5 s after the wake. It had stayed off once, the app's window not active again
    after the notifications were allowed: fixed the same day (`SleepReportWait`), not yet tried
    on a real Mac.
  - About read in six languages: nothing cut off.
  - 316 (the fix as committed), beside the full edition: mail prefilled for "Sleep Steward Lite",
    report with journal and log. Its "sleepDisabled (problem)" came from the full edition holding
    `disablesleep` for an agent, "appLocation" from the app running outside Applications.
- **2026-12-30, 2.1.1-rc.2 (308)**, power adapter and a TV (Philips, 1080p) as the external screen,
  "Do what macOS does", a Stay Awake session until turned off, lid closed for 1 min 23 s:
  - The "very hot" level was simulated ([README.md](README.md#keep-manual-steps-short)) instead of
    waiting 1 hour for "Longest time to stay awake"; both guards end in the same code.
  - 3 s after the level changed: `disablesleep 0`, session ended, notice `sessionEnded (heat)`; the
    notification "Sleep Steward no longer keeps your Mac awake", "It was getting too hot with the lid
    closed." was posted 3 s later. The owner missed the banner and read it, uncut, in Notification
    Center.
  - The Mac stayed awake for the 53 s left with the lid closed, with a `caffeinate -d` running (to
    keep the TV on), so this says nothing about a later idle sleep.
  - The session stayed unlocked with the lid closed, with "Lock the screen when the lid closes" on:
    as designed with an external screen (five readings, 15 s apart).
  - Not run: the time limit's own notice text and the battery warning.
  - Then "Sleep, even with a screen plugged in", same screen and adapter: lid closed 30 s, asleep
    after 6 s, one wake, no scheduled wake left.
- **2026-12-25, 2.1.1-rc.2 (308)**, signed, by DMG over rc.1 (305): DMG checksum, Gatekeeper
  ("Notarized Developer ID") and stapled ticket checked; app replaced in the Finder, opened from
  the shell, service running at once with no approval asked. No takeover, as expected: the
  daemon's code hash is the same in both candidates (its code did not change), so the rc.1
  process kept running. Diagnostics exported from the installed copy: 2.1.1 (308), every health
  check OK, `hibernatemode` 3, no Sleep Steward wake.
  - Changed texts, read by an agent in images rendered by the installed copy (six languages, light
    appearance): Safety, the AI agents help and the uninstall text of the App tab show the new
    wordings, nothing cut off. The Diagnostics footnote runs past the bottom of the scrolling
    window, so it was not seen in full; the uninstall confirmation was not opened.
  - Not run: the three notifications. "Sleep Steward no longer keeps your Mac awake" and the
    warning before sleep on battery need an external screen (none at hand that day); the
    low-battery hibernation needs a battery at 30 % or below (it was at 72 %).
- **2026-12-24, 2.1.1-rc.1 (305)**, signed, over the ad-hoc build 303 (so no takeover, and no update
  from 2.1.0 tried):
  - Checksum, `codesign`, `spctl` ("Notarized Developer ID") and the stapled ticket checked.
  - `--reinstall-service`: exit 78 (EX_CONFIG) until the approval, with an older copy of the app in
    the Trash. Once switched on, the service did not answer at first; the app registered it again by
    itself and it ran about 5 s after the approval, the Trash left as it was.
  - Settings kept, every health check OK, `hibernatemode` 3, no Sleep Steward wake.
- **2026-12-24, 2.1.1 ad-hoc (303)**, `main` at 50631dd, on battery, `hibernatemode` 3:
  - Lid closed, "Immediately", no agent working: hibernation asked at once, "Wake from Hibernate" at
    the lid opening 1 min 45 later, `hibernatemode` back to 3, no Sleep Steward wake left.
  - Lid open, "Immediately": Sleep Now, scheduled wake 61 s later, hibernated, woken from disk by a
    key, `hibernatemode` back to 3. The power log has the screen on for about 1 s at the scheduled
    wake.
  - Lid open, 5 minutes, Wi-Fi off: a key after about 1 min cancelled the plan ("user wake with lid
    open, 232 s before deadline"), no hibernation, no scheduled wake left.
  - Quitting during a Stay Awake session asks to confirm. Quit: the session ends and the Mac may
    sleep again. Cancel: the app and the session go on. "Do not ask again" was not tried.
- **2026-12-24, 2.1.1 ad-hoc (298)**, `main` at 139ee46, `hibernatemode` 3; only what changed since
  2.1.0 (#313, #314, #315):
  - Lid open, "Immediately": Sleep Now, scheduled wake 60 s later, hibernated ("Wake from
    Hibernate"), `hibernatemode` back to 3, no scheduled wake left.
  - Lid open, 5 minutes: woken after about 1 min, no hibernation, no scheduled wake left; the plan
    was cancelled by an agent's work in a dark wake, not by the key.
  - "Do what macOS does", lid closed on the power adapter: awake while Claude Code worked, asleep
    about 100 s after its turn ended, no hibernation planned.
  - "Do what macOS does" with battery settings on "Sleep", on battery: the menu header reads "On
    battery: stops using the battery after 1 hour asleep".
  - Not run: the "Stay Awake ended" notice (`NoticeTests`), the signed build.
- **2026-12-20, 2.1.0-rc.2 (286)**, from the DMG over 2.0.2 (269), `hibernatemode` 3:
  - The replaced app did not relaunch by itself (opened by hand); the daemon took over at its first
    connection.
  - Custom shortcut ⌃⌥⌘J recorded with Japanese input (Romaji) on, and on AZERTY; Sleep Now through
    it. ⌃⌥⌘S first did nothing: LayoutKeeper holds it, and macOS gives another app's hot key the
    keys first, so the field never sees them.
  - Sleep report at "Immediately" posted 21 s after the wake; it read "0 min asleep" for 23 s (fixed
    to "1 min", #306).
  - Lid closed with agents working: stayed awake, then "no longer keeping awake" at the lid opening.
    The plain lid sleep was not run (another agent session worked; lid code unchanged on a portable
    since 2.0.2).
  - Safety's screen lock row reads "After 5 seconds", as macOS; menu and diagnostics checked by
    snapshot.
  - Japanese layouts checked offline on 264 layouts: input methods use the ASCII layout behind them;
    the JIS 英数 and かな keys had no name (fixed, #306).
- **2026-12-18, 2.0.2-rc.5 (269)**: a watched app or agent working in a dark wake, lid open, holds
  `disablesleep` again, as in 2.0.1; by day (`docs/macos-behavior.md`, "Staying awake with the lid
  closed"). The night of 2026-12-17 to 18 on rc.4 was void.
- **2026-12-15, 2.0.2-rc.3 (248)**, from the DMG: idle CPU and memory
  ([measurements](../research/idle-cpu-memory-2026-12.md)).
- **2026-12-14, 2.0.2-rc.2 (237)**: with a watched command busy, dark wakes went back to sleep
  (`docs/macos-behavior.md`); that rule changed in rc.5.
- **2026-12-13, 2.0.2-rc.2 (237)**: Settings still opened over a full-screen app; a local build of
  #256 showed it on a desktop Space.
- **2026-12-12, 2.0.1 (230)**: Sparkle offered it to rc.3 and installed it; same daemon binary as
  rc.3 (same cdhash), so no takeover. The same day, a hibernation of 2 h 16 min (13:35 to 15:51) was
  consistent with `pmset -g log`; a journal copied in the 15 s after the wake does not show the
  power log's dates and causes yet (expected).
- **2026-12-11, 2.0.1-rc.2 (226), and 2026-12-12, 2.0.1-rc.3 (229)**: each installed over the
  previous candidate, the daemon took over by itself.
  - "Sleep Now requested" comes before "Session locked" (five times); the sleep report's times match
    the journal; an idle sleep of 5 h 47 min kept "Inactivity" (the 3-hour read fixed in rc.2).
  - Lid closed 1.9 s after Sleep Now's "will sleep": "lid closed while going to sleep" logged, the
    hibernation wake scheduled (rc.2 scheduled none, 2026-12-11 16:27 to 17:33).
  - A lid-closed sleep of 1 h 15 min hibernated after 60 min and resumed from disk, `hibernatemode`
    back to 3, no Sleep Steward wake left.
  - The power button wake reads "Power button" (Touch ID also unlocked the session).
- **2026-12-10, 2.0.1-rc.1 (223)**, over 2.0.0, the daemon took over by itself:
  - Music pause and resume and the screen lock before Sleep Now passed, but on the power adapter
    with another session's `caffeinate -is` running, so the Mac never really slept
    (`docs/testing.md`, "Test machines").
  - Order bug, fixed in rc.2: "Session locked" 21:38:29, "Sleep Now requested" 21:38:30.
  - Night run of ModelsBenchmarks (2026-12-10 21:49 to 2026-12-11 00:21, no `caffeinate`): the
    watched Ollama app kept the Mac awake on the power adapter, the daemon's "Watched apps at work"
    assertion held without a break, no sleep in `pmset -g log`.
- **2026-12-09, 2.0.0 build before rc.1**: uninstall put the app in the Trash with no prompt;
  service, hooks, wakes and Library leftovers gone, `hibernatemode` 3; an empty preferences file (42
  bytes) stayed in `~/Library/Preferences` (none on the Mac mini). Hooks arrive only at the
  welcome's Done. An old copy in the Trash did not block the service (same daemon binary, started
  at once).
- **2026-12-08, 2.0.0-adhoc.6 and 7**: screen times match `pmset -g log`; Hibernate Now requested
  then cancelled is journaled; the Touch ID wake comes before the unlock; no app shows the raised
  hand all the time.
- **2026-12-04, 1.1.0-rc.2 (130)**, failed: Sleep Now with an agent working only turned the screen
  off (#150); ⇧⌃⌘S with an encrypted disk plugged in aborted the app twice (#151). Both fixed after.

### Mac mini

- **2026-12-21, 2.1.0-rc.3 (287)**, "Several accounts" step 5 again: B's and A's preferences files
  gone, and still gone 30 s and 60 s later; B closed 13.4 s after the request. The uninstall took
  about 20 s (B's cfprefsd wait, then A's); since #307 (in 2.1.0) both waits overlap. The welcome
  after the reinstall read "Step 1 of 2" (rc.2: "1 of 1"): not a regression, the same 8.5 s
  `lsregister -dump` before registering ran in both; the owner clicked sooner this time.
- **2026-12-20, 2.1.0-rc.2 (286)** over rc.1, by DMG (the replaced app did not relaunch), "Several
  accounts" steps 1 to 6: no screen line on a switch, ⚠️ and "Uninstalling…" seen, B closed 4.6 s
  after the request, welcome "Step 1 of 1". One failure: B's preferences, cleared, were written back
  empty by cfprefsd 8 s after B quit (fixed in #306). A's journal read "launched 2.1.0" without
  "updated" after the DMG install (manual launch).
- **2026-12-20, 2.1.0-rc.1 (280)**, macOS 15.8.4, from the DMG over 2.0.2-rc.4 (264): takeover at the
  first launch, hybrid sleep on with the delay normalized to 0, Sleep Steward's own `hibernatemode`
  changes not journaled (a manual `pmset` one is), uninstall back to the original 25, welcome
  "Step 1 of 1", windows and texts on a desktop, agents switch, Hibernate Now with hybrid sleep off,
  Sleep Now with it on, the switch against a manual mode 3, a real power cut during sleep (resumed,
  WakeTime 4.9 s). "Several accounts" passed too, with findings fixed in #305. Not run: About, App
  tab, badge contrast, section 4. Store edition: `verify-appstore.sh` passed, on the MacBook.
- **2026-12-17, 2.0.2-rc.4 (264)**, macOS 15.8.4: hook reply and 2 s stdin, Apple menu Sleep greyed,
  assertions read from other apps, Sleep Now, Hibernate Now with the encrypted disk (no "Disk Not
  Ejected Properly"), clean uninstall and clean reinstall. Not run: welcome screens, windows and
  texts, keychain warning, delayed hibernation (hybrid sleep replaced it in 2.1.0).
- **2026-12-10, 2.0.1-rc.1 (223)**: sections 3, 3b, 6, the raised hand and the screen lock passed; the
  update from 2.0.0 took over the daemon by itself; "Old copy in the Trash" not run (the app was
  replaced in the Finder). After the night: the journal reads "Hibernated", the sleep report ends
  with "hibernated" (#218), the power button wake reads "Power button" (#185), `hibernatemode` 25 and
  no Sleep Steward wake.
- **2026-12-09, signed 0.0.0 build**: launchd refused the daemon (exit 78, "needs LWCR update")
  because older copies were in the Trash; emptying it fixed it (`docs/macos-behavior.md`).
- **2026-12-08, 2.0.0-adhoc.3**: every section of the plan of that day passed except the Mac's name
  (fixed in #179). On adhoc.6 the daemon would not start (exit 78, the Trash case above).
