# Manual tests: desktop Mac (Mac mini 2018)

> **Run only what changed** since the last passing run on this machine, with the area-to-step
> map in [README.md](README.md#run-only-what-changed). "Every release candidate" below means: the
> steps its changes touch, not the whole plan again.

What screenshots ([full.md](full.md)) and unit tests cannot check on a Mac with no lid and no
internal battery: the 2.0.0 desktop detection (`HibernateMode.isPortable`, an internal battery in
`IOPSCopyPowerSourcesList`) that removes every lid wording and lid option. Machine: the Mac mini
2018 (Intel, macOS 15.8.3, standard non-admin account: `log show` is refused, so the evidence comes
from `pmset`, the app's journal and the diagnostics report), see "Test machines" in
[../testing.md](../testing.md). Run this plan on each 2.0.0 build (ad-hoc builds
`2.0.0-adhoc.N`, then release candidates), before the final tag. Lid, battery and clamshell behavior stays covered on the MacBook by
[manual-full.md](manual-full.md); section D of that plan remains for the desktop checks that predate
2.0.0.

Do one step at a time; after each, the assistant reads the evidence and says pass or fail. The
external disk "Photos CS" is the owner's: ask before any step that touches a disk. Before
starting, note the current state (a desktop's `hibernatemode` is the owner's choice, 25 here, not
the portable default 3; Sleep Steward 2.1.0 records it as the original at its takeover and puts it
back at uninstall):

```bash
pmset -g
```

```bash
pmset -g sched
```

## Evidence the assistant reads after each step

```bash
pmset -g
```

```bash
pmset -g sched
```

```bash
pmset -g log | grep -E "Entering Sleep|Wake from|DarkWake" | tail -4
```

End of the run: `hibernatemode` back to the value noted before the run, no `SleepDisabled`, no
Sleep Steward wake in `pmset -g sched`.

## 1. Install the 2.0.0 build

Use the DMG of the build under test (`SleepSteward-2.0.0-adhoc.N.dmg` or `-rc.N.dmg`). An ad-hoc
build has no Developer ID: skip the `spctl` check of step 2 (it says "rejected") and open the app
once with Control-click > Open.

1. Quit Sleep Steward if it runs (menu bar icon > Quit Sleep Steward), open the DMG, drag
   Sleep Steward to Applications > Replace.
2. Check the signature (expect a successful verify and "Notarized Developer ID"):

```bash
codesign --verify --strict --deep /Applications/SleepSteward.app
```

```bash
spctl -a -vv /Applications/SleepSteward.app
```

3. Re-register the root service (needed when the previous install was an ad-hoc build; harmless
   with a signed one). Quit the app first: `open --args` passes nothing to a running app.

```bash
open /Applications/SleepSteward.app --args --reinstall-service
```

4. Turn the switch on once: System Settings > General > Login Items & Extensions > Background App
   Activity > Sleep Steward, and authenticate as an administrator. Do not turn it off and on
   again. If macOS quits Sleep Steward at that moment, open it again from the Applications folder.
5. Check the service:

```bash
launchctl print system/io.github.chanoj.sleepsteward.daemon | grep -E "state|last exit"
```

   `state = running`. `last exit code = 78` (EX_CONFIG) means macOS refused the new build: go back
   to step 3.
6. In the app: Settings > Diagnostics shows "Background service running", the menu bar icon is not
   crossed out, the Diagnostics health check is all OK or explained, and `pmset -g` is unchanged
   (still 25).

## 2. First run (welcome)

The welcome opens at the first launch of the fresh install.

1. Walk it: two screens on a desktop (three on a portable). Screen 1 asks "Should your Mac mini stay
   awake while AI agents work?" (choices: stay awake while they work, or sleep as usual), screen
   2 is the approval ("Allow Sleep Steward in System Settings", or "already allowed"). There is no
   hibernation screen: hybrid sleep is on from the takeover. Screen 1's "Sleep as usual" says
   "sleeps when its screen turns off, unless an app prevents it". When the service already runs,
   the approval screen is skipped (one screen, "Step 1 of 1").
2. Checks: no screen mentions the lid, a bag, clamshell mode, a battery or hibernation; "Back" works
   on every screen after the first and keeps the choice made. Click Done, then check Settings >
   General: "Hybrid sleep" is on, and `pmset -g | grep hibernatemode` says 25.

## 3. Windows and texts on a desktop

1. Settings > Diagnostics > "What keeps my Mac awake?": the intro must NOT contain "Closing the
   lid still follows your Sleep Steward settings." (that sentence is portable-only).
2. Sleep report: turn on Settings > Diagnostics > "Sleep report" (off by default; it reports
   sleeps of 4 hours or more). Quit the app, then lower the minimum sleep to 2 minutes:

```bash
defaults write io.github.chanoj.sleepsteward sleepReportMinimumMinutes -int 2
```

   Open Sleep Steward again, Sleep Now (⌃⌘S), wait 2-3 minutes, wake with a key. The "While your
   Mac slept" notification (after unlocking, when the screen was locked) gives the times ("23:12-07:31"; from 24 h asleep, the days too: "Dec 12 at 9:20 AM - Dec 18 at 1:12 PM", and from 48 h "6 d 4 h") and how long the Mac slept (and
   "hibernated" when it did) but neither "on power adapter" nor "battery ... %". It may come up to
   a minute after the wake: its duration and times are those of the journal's "Woke up" line
   (macOS's sleep time from `pmset -g log`, not the time Sleep Now was asked). Then remove the
   test key:

```bash
defaults delete io.github.chanoj.sleepsteward sleepReportMinimumMinutes
```

3. Diagnostics report of the installed copy; read it: the journal description mentions neither
   lid, power adapter nor battery on a desktop:

```bash
/Applications/SleepSteward.app/Contents/MacOS/SleepSteward --export-diagnostics /tmp/sleepsteward-diagnostics.txt
```

4. Settings > Diagnostics: while idle with hybrid sleep on and `hibernatemode 25`, the "Hibernation
   mode" row is OK. Hybrid sleep off with mode 0 is OK too; any other mode (change it by hand to
   test, then put it back) makes the row warn "changed by something else" (its explanation says "for
   hybrid sleep" with the switch on, "because hybrid sleep is off" with it off), and Sleep Steward
   does not set it back (2026-12-18). The report's `hibernatemode:` line reads
   `M (expected E, original O)`. Whenever that row shows its fix, the Copy Command on this Mac proposes the desktop
   value `sudo pmset -a hibernatemode 0` (3 on a portable; pinned by the unit test
   `theFixProposesTheHibernatemodeOfThisMacKind`). The "disablesleep" row's message, when it
   appears, says "your Mac cannot sleep" with no lid mention.
5. Walk every settings tab and the menu bar menu. Expected on a desktop: five tabs (no Rules, no
   Safety); General has no lid picker and no battery section, "Immediately" is not among the
   hibernation delay picker (a "Hybrid sleep" switch with the "Recommended" tag instead, and its
   note about a power cut), and "Require password after screen sleep" is in General; the menu header
   says "Sleeps when its screen turns off" (with no agent working: an agent's hook replaces that
   line) and "Hybrid sleep: survives a power cut" (shield symbol; no "Hibernates after …"), no lid
   or battery line, and no "Hibernate Now" item; About's tagline and every text name the
   "Mac mini", never "Macmini8,1". General's "Sleep when inactive" is the section's first row,
   shows the "Turn display off when inactive" value (as `pmset -g` `displaysleep`, "Never" for 0),
   and its "Change…" button opens System Settings > Lock Screen; back from there, a changed value
   shows. Record every lid or battery mention left (ⓘ popovers
   included). The assistant cannot check these windows itself: `--preview-settings --desktop`
   shows the desktop layout but runs on its own Mac; Accessibility access for `osascript` is not
   granted on the Mac mini.
6. Badge contrast: open Settings > Diagnostics in the light appearance, then in the dark one
   (System Settings > Appearance): the tab badge and every row symbol stay readable in both
   (WCAG AA since #171). By eye.

## 3b. AI agents switch (2.0.0-adhoc.5)

1. Settings > Stay Awake: no "AI agent hooks" row and no Install or Remove Hooks button. With the
   welcome's agents choice, Claude Code is listed with its state, and Ollama too when it is
   installed ("Idle", no remove button); "Add App…" does not offer Ollama, LM Studio or Aider.
2. Turn "Stay awake while AI agents work" off. The assistant checks that no agent file holds the
   hook (the grep of section 7, step 4) and that Ollama left the list. Turn it on again: the hook
   is back in `~/.claude/settings.json`.

## 4. Apple menu > Sleep greyed while Sleep Steward holds disablesleep

1. Quit every AI agent session first: a working agent's hook holds `SleepDisabled 1` and masks
   this check. Menu bar icon > Stay Awake > For 15 minutes. The assistant checks:

```bash
pmset -g | grep SleepDisabled
```

   `SleepDisabled 1` while the session runs.
2. Open the Apple menu: the Sleep item is greyed out. Open the Sleep Steward menu: its header
   carries the line "> Sleep is greyed out: use Sleep Now" after the Apple logo.
3. Settings > Diagnostics > "What keeps my Mac awake?": under "Sleep Steward", the note "While
   Sleep Steward keeps your Mac awake, Apple menu > Sleep is greyed out. Use Sleep Now in the
   Sleep Steward menu."
4. Menu bar icon > Turn Off Stay Awake. Checks: the header line and the note are gone, and
   `SleepDisabled` is gone from `pmset -g`. On this Mac the Apple menu's Sleep can stay greyed
   for about 2 minutes after an agent turn: wait, then check again.

## 5. Keychain warning before the first "Always Allow" dialog

Since 2.1.0 a desktop Mac has no screen lock switch left to show this warning ("Lock the screen
when your Mac sleeps" became "Require password after screen sleep", the macOS setting). The disk
variant of the dialog (Hibernate Now with the encrypted "Photos CS" plugged in, hybrid sleep off)
touches the owner's disk: ask first. The lock variant is checked on a portable (lid lock).

## 5b. Former "Lock the screen when your Mac sleeps" users (2.1.0)

Only on the update from 2.0.x, and only if that switch was on (`defaults read
io.github.chanoj.sleepsteward lockBeforeSleep` prints `1` before the update).

1. Note `sysadminctl -screenLock status` (the assistant reads it).
2. Update to 2.1.0. If macOS's delay is off or longer than a minute, one notification arrives:
   "Your Mac no longer locks on its own when it sleeps"; a click opens Lock Screen settings. With
   "Immediately" or up to a minute, none.
3. The key is gone (`defaults read ... lockBeforeSleep` fails); at the next launch, no notification.
4. Settings > General: "Require password after screen sleep" shows the same value as Lock Screen
   settings.

## 6. Sleep journal and hibernation on a desktop

1. Sleep Now (⌃⌘S), then wake with a key (a first mouse click after a Bluetooth dark wake can
   start a dark wake only: use a key).
2. With hybrid sleep off (Settings > General), Hibernate Now (⇧⌃⌘S), confirm: it sets a temporary
   25. The power light goes off more than 20 s after the sleep (the image is being written). Wake
   with a key. With hybrid sleep on, the menu has no Hibernate Now and ⇧⌃⌘S does nothing.
3. Settings > Diagnostics > Sleep journal > Show. Checks on a desktop: no Battery column; the
   "Copy" button at the bottom copies the shown days as text (paste it in TextEdit); no lid-opened or
   lid-closed lines ever; wake lines carry no lid detail and no "lid" reason; after Hibernate Now,
   "Hibernate Now requested", the screens and lock lines, then one "Hibernated" line (no "Went to
   sleep" after it) and a wake with "hibernated" in its details; "Went to sleep" or "Hibernated"
   says "Asked by Sleep Steward" after Sleep Now and Hibernate Now, "Apple menu" after Apple menu >
   Sleep, "Inactivity" after the idle delay; `pmset -g log` says "Wake from Standby" for both
   wakes on this Intel Mac (memory and disk alike), so the journal says neither "resumed from
   memory" nor "resumed from disk"; no lid-restore wording anywhere. With hybrid sleep on, Sleep
   Now reads "Went to sleep", never "Hibernated" (2026-12-18).
4. After the wake:

```bash
pmset -g | grep hibernatemode
```

```bash
pmset -g sched
```

   `hibernatemode` is 0 again after the Hibernate Now of a hybrid sleep off run (25 with it on),
   no Sleep Steward wake left.

## 6b. Hybrid sleep (2.1.0)

No delayed hibernation on a desktop any more: Sleep Steward schedules no wake after a sleep (only
where `hibernatemode` cannot be read or set, as on some Apple silicon Mac minis, the 2.0.x delay
picker and delayed hibernation stay).

1. Right after the first launch of the new build (record the mode before it with `pmset -g`): the
   mode is 25 and General shows "Hybrid sleep" on, unless the mode was not 25 and the delay was
   "Never" (then 0, switch off). `pmset -g | grep hibernatemode` and Diagnostics agree.
2. Sleep Now, wait 1 minute, wake with a key: back at once (about 2 s), no progress bar,
   `pmset -g sched` shows no Sleep Steward wake, the journal says "Went to sleep", never
   "Hibernated".
3. Turn the switch off: the mode is 0 at once. Turn it on: 25. Change another setting with the
   switch untouched, then set the mode by hand with `sudo pmset -a hibernatemode 3`: nothing sets it
   back (not at the setting change, not at a wake); Diagnostics warns "changed by something else"
   and the menu header no longer says "Hybrid sleep: survives a power cut". Turning the switch off
   and on again sets 25.
4. Power cut (only with the owner's agreement; once, 30 s, with a document open): the same session
   comes back after the FileVault password, in about 5 s, windows restored. Journal: no resume
   line (nothing in the logs tells it from a plain wake).

## 7. Clean uninstall

1. Settings > App tab > "Uninstall…", confirm. The app restores the sleep settings
   through the service, removes its hooks from every agent file, unregisters the service and the
   login item, clears its preferences, moves itself to the Trash (macOS may ask for Touch ID or
   the password) and quits.
2. SleepSteward.app is in the Trash; if the Finder shows it instead (always on a standard
   account), move it there: macOS asks for an administrator's name and password.
3. The assistant checks:

```bash
pmset -g
```

   `hibernatemode` as noted before the install (the original recorded at the takeover, even if it
   was not 25), no `SleepDisabled`.

```bash
pmset -g sched
```

```bash
launchctl print system/io.github.chanoj.sleepsteward.daemon
```

   "Bad request." or "Could not find service": the service is gone (macOS 15 prints the first
   one for a label it does not know).

```bash
ls /Library/LaunchDaemons/io.github.chanoj.sleepsteward.daemon.plist
```

   No such file.

```bash
defaults read io.github.chanoj.sleepsteward
```

   The domain does not exist (2.0.0-rc.2 left Sparkle's `SU…` keys: fixed).
4. No Sleep Steward hook and no backup left in any agent file (no output expected; agent transcripts
   in `projects` folders are skipped, they quote the command):

```bash
grep -rl --exclude-dir=projects "SleepSteward.app/Contents/MacOS" ~/.claude ~/.codex ~/.gemini ~/.cursor ~/.vibe ~/.kiro 2>/dev/null
```

5. Reinstall the build for the next run (back to section 1).

## 8. Still to verify on a portable

Everything lid or battery is covered on the MacBook by [manual-full.md](manual-full.md) (parts B
and C) and the UI plan [full.md](full.md): the welcome's lid screen (3 steps), the lid sentence of
"What keeps my Mac awake?", the sleep report's "on power adapter" and "battery ... %", the
diagnostics fix proposing `hibernatemode 3`, lid-close sleep and delayed hibernation, screen
dimming with the lid closed, the battery floor guard, and the lid lines and lid wake reasons in
the journal.
