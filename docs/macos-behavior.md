# macOS behavior seen on real Macs

What Sleep Steward relies on, as observed. Unless stated otherwise: MacBook Pro M5 Pro, macOS 27.2.1.
The probes are in [`spike/`](../spike/README.md). Facts about one feature's design are in
[architecture.md](architecture.md); about the Mac App Store edition in
[app-store-edition.md](app-store-edition.md).

## Lid, sleep and hibernation (2026-11-26, `spike/probe.swift`)

1. **Lid detection without polling**: `IOServiceAddInterestNotification` on `IOPMrootDomain`,
   message `kIOPMMessageClamshellStateChange` = `0xE0034100`, argument bit 0 = closed, bit 1 =
   clamshell causes sleep. It fires at once on close; a wake brings two "open" messages and no
   spurious close: react only to the open -> closed transition. The IOKit `iokit_common_msg`
   macros are not imported into Swift: define the constants by hand.
   **"Has powered on" can come before the screen**: `kIOMessageSystemHasPoweredOn` is sent once,
   and "System Capabilities" can still read 9 (dark wake) then; it reads 15 about 100 ms later,
   when `NSWorkspace.didWakeNotification` arrives (macOS 27.3, 2026-12-30, same inside and outside
   the sandbox). A dark wake sends no `didWakeNotification`. Sleep Steward Lite waits for either
   (`WakeSignals`). The daemon reads the capabilities once: it handled the message about 300 ms
   later and read 15 at each of 19 wakes (2026-12-25 to 30), by timing, not by design.
2. **`pmset sleepnow`**, even as a normal user, puts the Mac to sleep in clamshell mode despite
   `caffeinate -i`, audio and Electron assertions ("Software Sleep" in `pmset -g log`). No need to
   kill or release assertions. No re-sleep loop after the wake.
3. **`standbydelayhigh` / `standbydelaylow` do nothing on Apple silicon**: `pmset` accepts them
   silently, they never show in `pmset -g`, and `HibernateStats` keeps both at 0. The Mac slept
   566 s with a 120 s delay and never hibernated.
4. **`hibernatemode 25` works**: "Wake from Hibernate" after a lid-close sleep. So the daemon does
   delayed hibernation itself: on sleep, it schedules a wake after the delay
   (`IOPMSchedulePowerEvent`, root); on that scheduled dark wake it sets `hibernatemode 25` and
   sleeps again; on a user wake or after hibernation it restores the saved `hibernatemode` (3 by default on
   portables, 0 on desktops per `man pmset`; not read on a fresh desktop).
   The scheduled wake also comes with the lid closed (a 1 h 15 min sleep hibernated after 60 min,
   MacBook, 2026-12-12, `test-plans/manual-runs.md`). Not verified there: whether the re-sleep
   happens before the display wakes.
   With the lid open the scheduled wake lights the screen (MacBook, macOS 27, power adapter,
   2026-12-24): a full wake ("Wake from Deep Idle ... rtc/HID Activity"), the lock screen shows for
   about 1 s, then the display turns off and the Mac hibernates.
5. **Sandboxed app, no root** (2026-11-26, `spike/store-sandbox/`): the lid notification and
   `IOPMSleepSystem` work with only `com.apple.security.app-sandbox` (lid test passed in clamshell
   mode); `IOPMSchedulePowerEvent` and `hibernatemode` need root, so no hibernation.
6. **A desktop Mac has no internal battery** (Mac mini 2018, 2026-12-05): `IOPSCopyPowerSourcesList`
   holds no `kIOPSInternalBatteryType` source, which is how `HibernateMode.isPortable` tells
   desktops from portables; there the daemon journals no lid detail (`hasLid: false`), and the app
   shows no lid wording.

macOS does not lock the screen on sleep by default (seen 2026-11-30).

`sysadminctl -screenLock status` reads Lock Screen's "Require password after screen saver begins or
display is turned off" without an administrator, and answers on standard error: "2026-12-18
15:45:45.149 sysadminctl[14962:2935770] screenLock delay is 5 seconds" (MacBook Pro M5 Pro, macOS
27.3, 2026-12-18). The binary's strings also hold "screenLock delay is immediate", "screenLock is off" and "Unknown
state for screenLock (%@)"; those are not seen printed yet.

Journal sources (2026-12-04, MacBook Pro M5 Pro, macOS 27.2):

- `pmset -g log` works without an administrator and keeps weeks of lines (25 000 here, about 1 s
  of CPU to print). Each line: date with offset, domain, tab, message. `Wake` lines say "Wake from
  Hibernate" or "Wake from Deep Idle" and the cause ("Wake from Standby" on the Intel Mac mini,
  from memory or disk alike: read as unknown); `DarkWake` lines come for each dark wake
  (up to 39 in one night here); `Notification` lines say "Display is turned on/off". No line says
  why the Mac shut down.
  Wake causes seen here: "smc.sysState.Wake(0x70070000) lid SMC.OutboxNotEmpty
  RTP.multi-touch/UserActivity Assertion" (lid opened) and "smc.sysState.Wake(0x70070000) pwrbtn
  SMC.OutboxNotEmpty/UserActivity Assertion" (Touch ID / power button, 2026-12-08); the IOKit
  reason of the second says only "UserActivity", read as keyboard, mouse or trackpad. Out of
  hibernation with the charger plugged in as the lid opened (2026-12-12): "charger
  IOPortFeatureLDCM.measurement/UserActivity Assertion", read as the power adapter (was keyboard,
  mouse or trackpad in 2.0.1).
- `sysctl kern.sleeptime` (readable by anyone) is the kernel's last sleep, updated at every
  sleep including the return to sleep after a dark wake: 23:40:00 here for a pmset "Sleep" line
  at 23:39:57. `kern.waketime` is the last wake, dark ones included.
- With `disablesleep 1` (Sleep Steward holding sleep for an agent), macOS sends "will sleep" when the
  screens turn off, then "did wake" (full) with no sleep: `pmset -g log` has no Sleep or Wake
  line between them, only display and assertion lines (Intel Mac mini 2018, macOS 15.8.3,
  2026-12-05, rc.3). `kern.sleeptime` does not move then (deduced from the kernel's behavior
  above, not yet read on that Mac).
- `pmset -g log` on the Intel Mac mini 2018 (macOS 15.8.3, rc.4, 2026-12-05):
  - "will sleep" comes when the screens turn off, the "Entering Sleep state" line up to 16 s
    later (21:22:51 / 21:23:07, 21:06:31 / 21:06:46). The app's "screens did sleep" came 14 s
    after the "Display is turned off" line once (21:03:19 / 21:03:33).
  - Sleep causes, in quotes: Apple menu "Software Sleep pid=176" (176 = loginwindow); Sleep Steward's
    Sleep Now "Entering DarkWake state due to 'Software Sleep pid=3312'" then "Entering Sleep
    state" with the same short-lived pid (its `pmset sleepnow`); idle "Idle Sleep"; back to sleep
    after maintenance "Maintenance Sleep". ⇧⌃⏏ only turns the screens off; a short press of the
    power button does nothing.
  - Wake causes, after "due to": "EC.PowerButton/User" (power button),
    "EC.Bluetooth/UserActivity Assertion" or "EC.Bluetooth/HID Activity" (keyboard, mouse or
    trackpad, not told apart), "EC.WoL/Network", "EC.RTC/Maintenance" (scheduled wake),
    "EC.Bluetooth/Maintenance" (maintenance). A first mouse click gives "DarkWake from Standby
    [CDN] : due to EC.Bluetooth/Maintenance" (nothing visible), a second one "DarkWake to
    FullWake from Standby [CDNVA] : due to HID Activity"; a key wakes it at once. After a power
    cut: a boot, no Wake line.
  - In `hibernatemode` 25 the power light goes off more than 20 s after the sleep (the image is
    being written).
- `IOPMrootDomain` "Last Sleep Reason" holds the latest sleep's reason, including the returns to
  sleep after dark wakes ("Sleep Service Back to Sleep"): not the cause of the sleep a person
  sees; `pmset -g log` is used instead.
- `IOPMrootDomain` "IOHibernateState" was 2 after a wake from hibernation (not used: not checked
  after a wake from memory).
- powerd publishes its settings at the SCDynamicStore key
  `State:/IOKit/PowerManagement/CurrentSettings` ("Hibernate Mode", "System Sleep Timer" in
  minutes), readable without spawning `pmset`.
- The battery percentage can rise during a sleep on battery (MacBook, macOS 27): 80 % to 82 %
  over a 1 h 15 min lid-closed sleep with a hibernation (2026-12-12), 80 % to 84 % over a 1 h 4 min
  one (2026-12-09). `pmset -g log` read "Charge:80%" at every dark wake and at the wake; macOS
  showed 82 % right after it, while the raw capacity was 6402 of 8239 mAh (78 %). macOS
  recalibrates its estimate after the battery rests; the journal and the sleep report show
  macOS's percentage.
- Lid closed right after Sleep Now (MacBook, macOS 27, 2026-12-11): the daemon got "will sleep"
  at 16:27:36, the lid message at 16:27:39 and macOS logged "Entering Sleep state" at 16:27:41.
  Dark wakes followed every 10 to 20 minutes, and the daemon's `pmset sleepnow` in one of them
  (16:37:39) sent it no "will sleep": a plan left for "will sleep" never ran.
- `notifyutil -g com.apple.iokit.hid.displayStatus` read 0 with the screen on: not used for the
  screens.

### Idle sleep on a desktop Mac (2026-12-08)

System Settings has no "computer sleep" delay on a desktop (macOS 14 and later): the Mac sleeps
when its screen turns off, set in Lock Screen > "Turn display off when inactive" (`displaysleep`);
Energy > "Prevent automatic sleeping when the display is off" sets `sleep 0`. The Mac mini 2018
(macOS 15) had `displaysleep 10`, `sleep 1`. Its `IOPlatformExpertDevice` gives `product-name`
"Macmini8,1" (the model identifier); Apple silicon Macs have the marketing name in
`IODeviceTree:/product` ("MacBook Pro (16-inch, M5 Pro)") and none on the platform device. The
strings were read from `LockScreen.appex` `Localizable.loctable`.

### Login window loop after a hibernation, FileVault on (Mac mini, 2026-12-09)

Mac mini 2018 (Intel, macOS 15), FileVault on, Apple Magic Keyboard (Bluetooth), rc.4: Hibernate
Now (`hibernatemode 25`), asleep 6 min, woken by a key. The Mac resumed from the hibernation image;
loginwindow logged "MKBUnlockDevice returned: -3" and "we stopped at EFI loginwindow but user does
NOT match", then looped (account list, one account, back again) with SceneKit "Failed to create
display link" errors; WindowServer and loginwindow logged nothing after about a minute, and the
owner had to hold the power button. No panic, hang or spin report. Sleep Steward's daemon wrote
two routine lines meanwhile. The same Hibernate Now on rc.3, woken with the power button, unlocked
normally. Not proven to be macOS alone: the control test (Apple menu > Sleep in mode 25, keyboard
wake) was not run (owner's choice). Logs of a previous boot need an administrator:
`sudo log show --start ... --end ...`.

## Hybrid sleep on the Intel Mac mini (2026-12-18)

Mac mini 2018 (Intel), macOS 15.8.4, FileVault on. The Mac cuts its power about 1 minute after it
sleeps (low power draw detection), so at `hibernatemode 0` the memory is lost then. Two runs, the
second with the macOS lock after 5 s. Design: `docs/superpowers/specs/2026-12-18-desktop-hybrid-sleep-design.md`.

- **`hibernatemode 3` writes no image.** The kernel logs `PMRD: hibernateMode 0x0`. A power cut
  during sleep gives a cold boot (startup chime, FileVault password, boot progress bar), session
  lost. `man pmset` says mode 3 copies the memory to disk: wrong on this Mac.
- **`hibernatemode 25` writes the image at sleep entry** (`hibernate_setup`, under 2 s) and behaves
  as a hybrid sleep, not as the laptop hibernation (which powers off and wakes slowly):
  - without a power cut the Mac wakes in about 1.6 s ("Wake from Standby", no progress bar); "Hibernate
    read took" is logged at every wake (0.2 s): it restores from the image each time, only fast;
  - after a 30 s power cut it resumes the same session in about 5 s: Apple logo 2-3 s, no chime,
    the FileVault pre-boot password (which also unlocks the session), windows restored, WakeTime
    4.9 s. Without a cut, only the macOS lock password (no pre-boot unlock), WakeTime 1.6 s.
- **No log line tells the two wakes apart**: both read "Wake from Standby", `IOHibernateState` is 2
  and `isWakingFromHibernate` is 1 in both, `kern.boottime` and `ShutdownCause` do not change. The
  journal cannot show a resume after a power cut.
- In every mode `pmset sleepnow` turns the display off at once and enters sleep about 15 s later; a
  key press in that window cancels the sleep. Not a cost of mode 25.
- Not checked: Apple silicon desktops (some report `pmset -g` listing no `hibernatemode`, and not
  settable; a test script was handed to someone with one, results to be added here), sleeps of
  several hours, FileVault off. Apple silicon laptops in mode 25 wake from disk in about 18 s.

## External disks and hibernation

1. **Hibernation cuts the power of the ports, sleep does not.** A volume still mounted when the
   Mac hibernates is gone at wake: the kernel logs a "dangling mount" for it, and Finder shows
   "Disk Not Ejected Properly: Eject “Photos CS” before disconnecting or turning it off." Seen on
   2026-12-02 and again on 2026-12-04 (APFS FileVault SSD on Thunderbolt, lid-close hibernation
   with the delay set to "Immediately").
2. **Only "Hibernate Now" unmounts disks first**
   ([architecture.md](architecture.md#hibernate-now-and-external-disks)): a lid-close
   or delayed hibernation still leaves them mounted, so the notification comes (to cover in a later
   version, decided 2026-12-04).
3. **An unmounted FileVault volume locks at once**; `diskutil mount` cannot unlock it (macOS 15.8.3,
   2026-12-03; macOS 27.2.1, 2026-12-04).
4. **When the power comes back, macOS mounts an encrypted volume again by itself** if its
   passphrase is in the keychain (macOS 27.2.1, 2026-12-04: `mount_apfs` about 9 s after the wake
   from hibernation, without a dialog).
5. **A desktop Mac in `hibernatemode 25` keeps its disks powered when the power was not cut**: see
   "Hybrid sleep on the Intel Mac mini" above.
6. **Unmounting asks for the removable-volume permission once per designated requirement.** The
   first "Hibernate Now" with an external disk shows "Sleep Steward.app would like to access files
   on a removable volume" (Mac mini, macOS 15.8.4, 2026-12-17, 2.0.2-rc.4 after 2.0.1-rc.1).
   The installed Developer ID app's requirement is the bundle id plus team `PSY3QM6WKK`, so later
   Developer ID updates do not ask again (2.0.2-rc.4 -> 2.1.0-rc.1 from the DMG, 2026-12-20: no
   prompt at Hibernate Now with the same disk); ad-hoc builds do.

## Staying awake with the lid closed

- `pmset -a disablesleep 1` is the only setting that also stops the lid-close sleep of a Mac
  without external display. It must be set before the lid closes: a Mac without display sleeps at
  once otherwise.
- With `disablesleep 1`, macOS can still send "will sleep" (`kIOMessageSystemWillSleep`) and not
  sleep: see "Lid, sleep and hibernation" above.
- `disablesleep 1` set during a dark wake keeps the Mac in it, display off, for as long as it
  is held: MacBook Pro M5 Pro, macOS 27.2, lid open on the adapter, 2026-12-12. After an idle
  sleep, Sleep Steward took it for Ollama at each maintenance dark wake; macOS ended five of them
  with "Entering Sleep state due to 'Dark Wake Thermal Emergency'" (thermal level heavy within
  2 min), then logged "Ignored DarkWake thermal emergency signal" at 23:57 and stayed in the dark
  wake until `disablesleep 0` at 05:32. Only "DarkWake" and "Sleep" lines mark it in
  `pmset -g log`; the daemon heard no `has powered on`, only clamshell messages (capabilities 9).
  2.0.2-rc.1 to rc.4 set no `disablesleep` in a dark wake (rc.5 sets it again, lid open; see the
  next point): on 2.0.2-rc.2 (same Mac,
  2026-12-14), after an idle sleep at 07:39 with a watched command busy at 80 % of a core, the
  dark wakes of 07:44 (10 s) and 07:59 (3 min, "darkwake-load: working" logged) both ended in
  "Maintenance Sleep", until a full wake at 08:17.
- Without `disablesleep`, a long job in dark wakes runs in cycles (MacBook Pro M5 Pro, macOS 27.2,
  lid open, 2026-12-17 to 18, Ollama): about 50 "Entering Sleep" lines, mostly "Dark Wake Thermal
  Emergency" then "Maintenance Sleep" with 900 s timers, ~34 answers of 900 to 1830 s instead of
  10 to 25 s. That "emergency" is macOS's dark wake rule on "thermal level heavy" (seen within
  2 min of the dark wake start), not a danger: "heavy" is the plateau of any long job (see
  "Thermal levels"), no temperature in degrees was measured, and on 2026-12-12 macOS itself logged
  "Ignored DarkWake thermal emergency signal". The Mac only stays in a dark wake, display off.
- With `disablesleep` (2.0.2-rc.5, MacBook Pro, lid open, power adapter, 2026-12-18): idle sleep
  at 16:22:02, maintenance dark wake at 16:37:03; a script then started Ollama answers, the daemon
  saw Ollama working and set `disablesleep 1 (apps working)` at 16:37:22. Five answers of 1500
  tokens: 43 to 48 s (34 tokens/s, as awake), the fifth 100 s (15 tokens/s) while the thermal
  level was "heavy" (16:40 to 16:42); no "Dark Wake Thermal Emergency". `disablesleep 0` at
  16:43:37, when Ollama was done. The Mac then stayed in the dark wake until a key press at
  17:09:53, held by a Safari background task (Safe Browsing update, 32 min 50 s), not by Sleep
  Steward.
- Under `disablesleep`, with the lid closed, macOS leaves the built-in panel lit (2026-11-28):
  Sleep Steward sets its brightness to 0 itself.

## Thermal levels (2026-11-28)

- macOS publishes pressure levels through the notify key `com.apple.system.thermalpressurelevel`
  (0 nominal to 4 sleeping, public header `libkern/OSThermalNotification.h`).
  `ProcessInfo.thermalState` says "fair" for both moderate and heavy.
- Lid closed in the open, CPU and GPU loaded: heavy after about 70 s, steady for over 5 minutes,
  never trapping. Heavy is the plateau of long jobs.
- No temperature in degrees without private interfaces.
- Not verified: sleep on a very hot Mac (level never reached).

## Processes and power assertions

- `IOPMCopyAssertionsByProcess` needs no root. Assertion names can hold window titles or file
  names.
- About 5 ms per watched-app probe on real processes (Transmission, VLC, a busy command,
  2026-11-27).
- Agents run by node are found by their script (`KERN_PROCARGS2`). The Claude desktop app
  ("Claude") hosts Code sessions and is always busy, like the Cursor and Antigravity apps.
- The Claude desktop app holds an idle-sleep assertion ("Electron") with "Keep computer awake"
  off: its remote tools take it for 5 min, about every 30 min (2026-12-16, its `main.log`,
  `[keep-awake] claims=remote_tools`). The menu then says "Kept awake by Claude", correctly.

### GPU time per process (2026-12-08, MacBook, Apple silicon, macOS 27)

- The children of each `IOAccelerator` in the service plane are `AGXDeviceUserClient`s, one or
  more per process that uses the GPU (WindowServer, apps with a window, compute jobs). They are
  not registered: enumerate the accelerator's children rather than matching their class.
- Each has `IOUserClientCreator` = "pid 418, WindowServer" and `AppUsage`, an array of
  dictionaries whose `accumulatedGPUTime` is the GPU time used so far, in nanoseconds
  (`lastSubmittedTime` follows the uptime in nanoseconds). No root needed.
- Over 15 s: a synthetic compute load (`gpu-load.swift` of the macos-app skill) 78 % of the GPU's
  time at 0.7 % of a core; WindowServer 7 %; the Claude desktop app streaming text 4 %; idle
  apps with a window under 0.1 %.
- Intel Mac mini 2018 (macOS 15.8.3, 2026-12-08): the same counters are there (12
  `accumulatedGPUTime`); not measured under load.

## Background service (`SMAppService`)

- An ad-hoc build needs the switch in Login Items again whenever the daemon binary changes; the
  status turns green about 4 s after the switch (2026-11-28).
- Waiting for approval while checking every second costs about 2 % of a core more than running,
  mostly in macOS's `backgroundtaskmanagementd` (2026-11-28).
- `sfltool dumpbtm` asks for an administrator password at every call.
- An older copy of the app in the Trash blocks the daemon of a new install (Intel Mac mini,
  macOS 15, 2026-12-09): Background Task Management keeps the daemon item of that copy (still
  "allowed", so the switch turns on by itself), launchd kills the new daemon (Launch Constraint
  Violation, OS_REASON_CODESIGNING), its repair fails ("Unable to get updated LWCR", exit 78,
  "needs LWCR update | has LWCR" in `launchctl print`) and the switch turns itself off. A
  Developer ID build, `--reinstall-service`, a clean uninstall and a restart did not help.
  Emptying the Trash did: BTM's garbage collection dropped the Trash copy's records, rebuilt the
  item and the daemon started about 20 s later, with no click. `sfltool resetbtm` was not needed.
- The signed app cannot delete an older copy of itself from the Trash (MacBook, macOS 27.2,
  v2.0.0-rc.2, 2026-12-09): `FileManager.removeItem` fails with "you don't have permission to
  access it", although `stat` works and a shell can delete it. Delete Immediately in the Finder
  worked; the step then left, and once the switch was on, the daemon ran. On that Mac the Trash
  copy did not block the daemon: approving it was enough.

## Notifications

- **Uninstalling forgets the notification permission.** Once the app is in the Trash, `usernoted`
  logs "Removing missing application io.github.chanoj.sleepsteward"; the reinstalled app's first
  launch asks again ("Sending request for permission"), and the Diagnostics row reads "denied"
  until the person allows them (Mac mini, macOS 15.8.4, 2.1.0-rc.1, 2026-12-20). Expected: the
  row's INFO level and its button to System Settings cover it.

## Displays

- External display names (Apple silicon): IOKit `IOMobileFramebufferShim` > `DisplayAttributes` >
  `ProductAttributes` > `ProductName` ("DELL S2719DM" here, the same name as in System Settings).
- Wi-Fi SSID: `<redacted>` without Location Services permission (checked with
  `ipconfig getsummary en0`, macOS 27.2), so there is no Wi-Fi rule condition.

## Windows and tools

- `NSHostingController.view.fittingSize` stays zero on macOS 27.2: windows are sized with
  `sizeThatFits` (`FittedWindow`).
- A window of an agent app (`LSUIElement`) shown while another app is in full screen joins that
  app's Space and stays in front of it, even once that app is active again, whatever the
  activation call and with `.primary` or `.fullScreenPrimary`: 2.0.2-rc.2, which only changed
  the activation call, still did it. With `.fullScreenNone` in its collection behavior and
  `activate(ignoringOtherApps: true)` (or `activate(from:)` naming the front app), macOS moves to a
  desktop Space and shows it there, as Hammerspoon and Hidden Bar do; with a plain `activate()`,
  turned down, the window goes to the desktop Space without moving there (test app, then
  Sleep Steward's Settings opened from the menu, MacBook, macOS 27.2, 2026-12-13).
- `screencapture` from a shell started by a coding agent returns a black image: the menu bar is
  checked by eye.
- A SwiftUI `List` blocked VoiceOver, and section headers were read last (2026-11-28).
  Keyboard shortcuts on digits must use key codes (French layout).
- Gmail answers "400" to a long `mailto:` link (2026-11-28).
- Finder keeps dark icon labels on the DMG's light background in dark mode.
- On a standard (non-administrator) account, `NSWorkspace.recycle` of the app in
  `/Applications` fails without asking anything: Uninstall shows the app in the Finder, and the
  Finder's Move to Trash then asks for an administrator's name and password (Mac mini, rc.3,
  2026-12-09).
- The Apps launcher (macOS 27) shows one app per bundle identifier: a development build in `dist/`
  registered with Launch Services hid the installed copy (MacBook, macOS 27.2, 2026-12-09).
  `scripts/build-app.sh` takes its build out of the register when it ends.
- A bundle's localized name (`CFBundleDisplayName` in `InfoPlist.strings`, with
  `LSHasLocalizedDisplayName`) is shown by Finder and the Apps launcher only when the
  `CFBundleDisplayName` of `Info.plist` equals the file name: "SleepSteward" in `Info.plist` gives
  "Sleep Steward" (MacBook, macOS 27.2, 2026-12-09).
