# Hybrid sleep on desktop Macs (2.1.0)

Status: approved by the owner 2026-12-18. Full edition only (ClamStop Lite does not support
desktop Macs yet).

## Why

The owner's Mac mini loses power about 1 minute after it sleeps (low power draw detection). At
macOS's desktop default, `hibernatemode 0`, the memory is lost then: a cold boot, the session gone.
Sleep Steward's shortest hibernation delay on a desktop is 5 minutes ("Immediately" has been hidden
there since #176, whose comment wrongly assumed mode 25 was always set). The Mac mini is safe only
because the owner set `hibernatemode 25` by hand.

## What was measured (Mac mini 2018, Intel, macOS 15.8.4, FileVault on, 2026-12-18)

- `hibernatemode 3`: the kernel logs `PMRD: hibernateMode 0x0` and writes no image. A power cut
  during sleep gives a cold boot (startup chime, FileVault password, boot progress bar), session
  lost. `man pmset` says otherwise; it is wrong on this Mac.
- `hibernatemode 25`: the image is written at sleep entry (`hibernate_setup` under 2 s). Without a
  power cut the Mac wakes in about 1.6 s ("Wake from Standby", no progress bar); the kernel's
  "Hibernate read took" line shows it restores from the image every time, only fast (0.2 s).
  After a 30 s power cut it resumes the same session in about 5 s, no progress bar. It behaves as a
  hybrid sleep, not as the laptop hibernation (which powers off and wakes slowly).
- In every mode `pmset sleepnow` turns the display off at once and enters sleep about 15 s later;
  a key press in that window cancels the sleep. Not a cost of mode 25.
- Second run, mode 25, FileVault on, macOS lock after 5 s: without a cut, only the macOS lock
  password (no pre-boot unlock), WakeTime 1.6 s. After a 30 s cut: Apple logo 2-3 s, no chime, the
  FileVault pre-boot password (which also unlocks the session), windows restored, WakeTime 4.9 s.
  No log line tells the two apart: both read "Wake from Standby", `IOHibernateState` is 2 in both,
  `isWakingFromHibernate` is 1 in both, `kern.boottime` and `ShutdownCause` do not change. So the
  journal cannot show a resume after a power cut.
- Not checked: Apple silicon desktops (a test script was handed to someone with one; results to
  be added to `docs/macos-behavior.md`), sleeps of several hours, FileVault off.

## Apple silicon desktops (web research, 2026-12-18)

Nothing convincing on Apple silicon desktops, so they are handled like Intel ones for now (owner's
decision 2026-12-18). Warning signs, all to check on a real one before 2.1.0 ships:

- Apple silicon laptops in mode 25 wake from disk (about 18 s, password instead of Touch ID),
  unlike the Intel Mac mini ([MPU Talk, 2022](https://talk.macpowerusers.com/t/how-do-you-prevent-your-laptop-battery-from-draining-while-sleeping/26444)).
- Two unverified reports say `pmset -g` on an M1 or M2 Mac mini lists no `hibernatemode` and
  cannot set it.
- Apple DTS: modes 3 and 25 write the image the same way; 25 then powers RAM off to simulate a
  power loss ([Developer Forums, 2025](https://developer.apple.com/forums/thread/801831)).

So the code must cope with a desktop where `hibernatemode` cannot be read or set: no original
recorded, nothing changed, and "Hybrid sleep" not offered (Settings and welcome fall back to the
current desktop choices). If the Apple silicon test shows a slow wake every time, hybrid sleep is
hidden there before release.

## Goals

- A desktop Mac can sleep so that its session survives a power cut, from the welcome on.
- Keep it simple for the person: one switch, on by default.
- Uninstall puts back the `hibernatemode` found before Sleep Steward.

## Non-goals and anti-goals

- No change on portables.
- Never call this mode "hibernation" in public text: for the person it is a sleep that wakes at
  once and keeps the work through a power cut.
- Sleep Steward does not fight another tool over `hibernatemode`: it reports a change, it does not
  undo it in a loop.

## Approaches considered

1. **25 on every desktop, no choice** (first idea, 2026-12-17): simplest protection, but it
   overrides a person's chosen mode. Dropped by the owner.
2. **Hybrid sleep as one more choice of the delay picker** (chosen first on 2026-12-18): kept
   delayed hibernation on desktops. Dropped after the mockups: on the Mac mini mode 25 already
   restores from disk at every wake ("Hibernate read took" in both runs), only fast (read 0.2 s,
   wake 1.6 s), so waiting 5 minutes or 1 hour before hibernating brings nothing.
3. **A "Hybrid sleep" switch, no delayed hibernation on desktops** (owner's decision 2026-12-18,
   chosen): on = mode 25, off = mode 0 (sleep only).
4. **Hybrid sleep with mode 3**: the documented hybrid mode in `man pmset`. Ruled out by the Mac
   mini test (no image written).

## Design

### Setting

- No new setting: on a desktop the existing `hibernateDelayMinutes` stores the switch, 0 = hybrid
  sleep on, `never` = off (sleep only). Portables keep every value as today.
- Expected `hibernatemode` on a desktop while Sleep Steward is installed: 25 when hybrid sleep is
  on, otherwise 0. The master switch does not change it: turned off, the Mac keeps the mode its
  choice gave (owner's decision 2026-12-18).
- No delayed hibernation on a desktop any more: a desktop delay between 5 and 240 is treated as
  hybrid sleep on (see takeover).

### Daemon (`SleepStewardShared` / `SleepStewardDaemon`)

- Takeover on a desktop (first start with no original recorded: fresh install or update from
  2.0.x): read `hibernatemode` (read twice, as `hibernate` does; if unreadable, try again at the
  next start and change nothing) and record it as the original in `PersistedState` (new optional
  field, kept apart from `savedHibernateMode`, which belongs to the temporary 25 of a hibernation).
  Then hybrid sleep is on (saved settings delay 0, mode 25) unless the delay was `never` and the
  mode was not 25, in which case the mode is set to 0 (owner's decision 2026-12-18: a fresh install
  starts with hybrid sleep on, since its default delay is 1 hour; 2.0.x owners who had a delay or
  mode 25 wanted a disk copy already; those who chose Never keep plain sleep).
- Settings applied (`apply(settings:)`) on a desktop: a delay between 5 and 240 is saved as 0
  (hybrid sleep); if the expected mode differs from the current one, set it.
- Wakes: unchanged. `restoreHibernateMode` only undoes Sleep Steward's own temporary 25 (Hibernate
  Now with hybrid sleep off) by putting back `savedHibernateMode`; it never sets the expected mode
  on a wake, so a mode another tool set is never fought.
- `desktopHibernationDelay`: never schedules a wake on a desktop any more.
- Hibernate Now: offered only with hybrid sleep off (it would add nothing in mode 25); if called
  anyway, it behaves as today.
- A mode changed by something else: journaled as today (`hibernateModeChanged`), not undone.
- `restoreDefaults` (uninstall, `--restore-defaults`): also puts back the recorded original mode
  (any value, 0 to 25) and clears the record. Partial failure handling as today.
- A portable never records an original and never gets an expected mode.
- `hibernatemode` unreadable or not settable (reported on some Apple silicon Mac minis): no
  original recorded, nothing changed; the app then shows the desktop settings of 2.0.x (Hibernate
  delay picker), and delayed hibernation keeps working there as today.

### App

- Settings > General, desktop with hybrid sleep available: the "Hibernate" picker becomes a switch
  "Hybrid sleep" with the note "Your \(Mac.name) also saves its memory to disk as it goes to sleep,
  so your work survives a power cut." (exact wording and translations in the plan; French "Veille
  hybride"). The tab's summary text at the top says the same instead of "After 1 hour asleep, it
  saves its memory to disk and turns itself off (hibernation)".
- Menu header, desktop in hybrid sleep: "Hybrid sleep: survives a power cut" instead of
  "Hibernates after ...". It follows the real mode (`DaemonStatus.hibernateMode` is 25), not only
  the setting, so it never claims a protection another tool removed; Hibernate Now follows the
  setting (my call).
- Menu and hot keys in hybrid sleep: "Hibernate Now" and ⇧⌃⌘S hidden (not dimmed); the shortcuts
  line in Settings shows only ⌃⌘S.
- Welcome on a desktop: the hibernation step is removed (owner's decision 2026-12-18); the
  welcome has two screens there (one when the service is already allowed). Its result leaves the
  daemon's choice in place (hybrid sleep on, or what takeover kept). Portables keep three screens.
- Diagnostics (`HealthCheck`): on a desktop, while idle, a mode different from the expected one is
  a warning ("changed by something else"). On a portable the current rule stays (only a mode
  Sleep Steward did not put back is a warning). The diagnostics report adds the expected mode and
  the recorded original.
- Journal and sleep report: a sleep in hybrid sleep is a sleep, not a hibernation (today a desktop
  sleep in mode 25 is journaled as a hibernation, `systemWillSleep`). No journal event for a
  resume after a power cut: nothing in the logs tells it from a plain wake (second Mac mini run).

### Texts that must stay in step

- `docs/brand.md`: one line for desktop Macs (hybrid sleep: the session survives a power cut),
  changed before any public text. Laptop texts unchanged.
- Release notes 2.1.0: desktop Macs get hybrid sleep (on by default, also after the update unless
  "Never" was chosen); delayed hibernation is gone on desktops; uninstall puts back the previous
  mode.
- `docs/architecture.md` desktop section and the `hibernatemode` check paragraph; `docs/macos-behavior.md`
  (the Mac mini measurements above, and the `man pmset` mismatch); `docs/user-guide.md`; the desktop
  test plan; README translations only if their text changes.
- Every new string in de, es, fr, ja, zh-Hans.

## Left to the builder

- Name and shape of the new `PersistedState` field and of the expected-mode helper (shared code,
  tested in `SleepStewardTests`).
- Whether the takeover runs in the daemon start path or on the first settings load, as long as it
  runs once per install and before the first sleep.
- Screenshots: `scripts/screenshots.sh` desktop shots of Settings and the welcome (drop
  `welcome-3-desktop`).
