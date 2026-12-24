# To do

Open work after 2.0.0 (released 2026-12-09; Homebrew cask `sleep-steward` and the mach73.eu card
followed on 2026-12-10). Design notes per feature live in
[docs/architecture.md](docs/architecture.md); ideas open to votes are on GitHub Discussions.

## Next release

- 2026-12-24, **scope of 2.1.1** (owner): fix the minor findings of the three items below before
  any `v2.1.1-rc.1`; a candidate without them has no point. The release notes
  (`docs/release-notes/2.1.1.md`) are a draft: complete them with what users will notice, and only
  against 2.1.0 (bugs that came and went after 2.1.0 are left out). Owner's choices of 2026-12-24:
  quitting asks for confirmation only while Sleep Steward keeps the Mac awake (sparkles, hourglass
  or cup in the menu bar); "Do what macOS does" keeps its behavior (no delayed hibernation); no
  delayed hibernation on a desktop Mac; the three test items at the end of the list come before
  rc.1 too, each in its own pull request.
- 2026-12-22: **Hibernation after any sleep, lid open or closed** (the MacBook slept 8 h with the
  lid open on 2026-12-21 to 22 and never hibernated). Changes the daemon. "Hibernation with
  the lid open" run on the MacBook on 2026-12-24 (record below). Left, minor: a key that wakes the
  Mac before the deadline was not seen cancelling the plan on a real Mac: in both tries an agent
  resumed in a dark wake and put the hibernation off first (unit tests cover the key).
- 2026-12-22: **Settings do what their labels say** (audit of every label against the code):
  "Do what macOS does" in General is the lid action only, work (agents, apps, Stay Awake) wins over
  it everywhere, the stay-awake rule warning says the Mac still sleeps when idle, "Immediately"
  hibernates after any sleep. Changes the daemon. The "Do what macOS does" with work module passed
  on the MacBook on 2026-12-24 (record below). Low battery hibernation now
  comes before "Do what macOS does" too (Safety first). Minor findings left: Safety header wording, user
  guide battery floor line, agents "90 seconds" note, "Sleep when inactive" ignores `sleep 0`, quitting the app turns everything off silently. From
  the code review of the same day: the General Hibernate picker is greyed under "Do what macOS
  does" while a stay-awake rule still uses its delay. Fixed 2026-12-24 (changes the daemon): a lid
  opened in a dark wake no longer blocks the hibernation after a return to sleep without "will
  sleep"; `onPowerAdapterEnabled` (no control on screen) goes into the lid picker when read.
- 2026-12-22: **Settings against the code, in the four variants** (edition x kind of Mac). Fixed:
  a guard that lets go without a sleep ("Do what macOS does", screen and power adapter) no longer
  notifies "Your Mac went to sleep"; the menu hibernation line and the audio pause follow the lid
  plan, not General's lid action; Lite no longer names AI agents and chosen apps under "Do what
  macOS does". Tests: every `SleepPolicy` combination (1 536 cases), the Store limits on each, the
  Safety settings on a desktop. The heat guard no longer applies on a desktop Mac (it sent a very
  hot Mac working in a dark wake back to sleep; owner, 2026-12-24). Changes the daemon. Left, minor:
  - "Hibernate when the battery is low" says "once the lid is closed"; since "hibernation after
    any sleep", a lid-open sleep under the level hibernates after 1 minute too.
  - "Do what macOS does" means no hibernation at all (Sleep Now included): greyed picker, said nowhere.
  - The menu line "macOS decides when you close the lid, for now" also shows for General's
    lasting choice.
  - Desktop: the quit alert says "no hibernation" while hybrid sleep (`hibernatemode 25`) stays.
    The delayed hibernation nobody chose, when the takeover fails, is gone (2026-12-24); its picker
    and texts are still to remove.
  - Lite under "Do what macOS does": "Sleep when the Mac gets hot" and "Longest time to stay
    awake" only end Stay Awake, since macOS keeps the Mac awake (label still says "goes to sleep").
  - Stale comment: `StayAwakeTab` ("while Sleep Steward is off").
  - "Sleep when inactive" assumes the Mac sleeps when its screen turns off: wrong with macOS's
    "Prevent automatic sleeping" on (`sleep 0`; not checked on a Mac).
  - Tests to add: the summary, menu lines and "which setting shows in which variant" moved to
    `SleepStewardAppCore` and tested ("a hidden setting does nothing"); in CI,
    `--dump-accessibility` and `--dump-menu` of the four variants against reference files; a
    ledger of manual runs (machine x step x build) in place of the free lines below.

## 2.1.0 (released 2026-12-21)

- 2026-12-21: **2.1.0 released** (build 291, tag on f0a7230). Notes in
  `docs/release-notes/2.1.0.md`. The release run's CodeQL Swift job got no macOS runner within
  about 15 min (as for 2.0.2) and was rerun; `ci-unstick` watches branch CI, not tag runs.
  Website deployed by the release; `site/` rebuilt in ChanOJ/SleepSteward-site. Released without
  the Apple silicon hybrid sleep report (item under "Later"). To do: measure the two-account
  uninstall (about 14 s expected, 20 s in rc.3) at the next Mac mini run. Discussion 49 answered
  on 2026-12-21 (left open for a Stay Awake shortcut).

## 2.0.2 (released 2026-12-18) and earlier

- 2026-12-18: **2.0.2 released** (build 269, tag on 0316ff0, the rc.5 commit: `main` already
  carried 2.1.0 work). Fixes since 2.0.1, notes in `docs/release-notes/2.0.2.md`. The final
  build has the same version and build number as rc.5, so Sparkle offers nothing to rc.5. The
  release run needed reruns twice (rc.5's "Build and sign", the final's CodeQL Swift job: no macOS
  runner within about 15 min). Website deployed by the release; `site/` rebuilt in
  ChanOJ/SleepSteward-site#11. A later 2.0.x fix cannot land on `main` without the 2.1.0 work.
- 2026-12-18, `v2.0.2-rc.5` (a watched app or agent working in a dark wake, lid open, holds
  `disablesleep` again, as in 2.0.1): passed on the MacBook by day (details in
  `docs/macos-behavior.md`, "Staying awake with the lid closed"). rc.4's night of 2026-12-17 to 18 had been void.
- 2026-12-15, `v2.0.2-rc.3`, idle CPU and memory fixes (#265): checked on the MacBook the same
  day (build 248, installed from the DMG: Sparkle does not offer candidates), with
  KeepingYouAwake, Amphetamine and the Adrafinil and goguma apps quit (their background helpers
  still ran): over 3 min at rest, Settings open, app 0.04 %, daemon 0.11 %,
  `backgroundtaskmanagementd` and `smd` 0.0 %, about 0.15 % in all against 1.1 % on 2.0.2; 2 BTM
  requests a minute from the app (36 before); app wakeups 0.24/s (1.4 before). Memory, Settings
  open 1 h: footprint 45 MB throughout, heap +130 KB (+5 MB/h before), no more
  `ObservationTracking` growth. Fixed.
- 2026-12-15: memory growth and idle CPU, measured on the owner's MacBook against KeepingYouAwake,
  Amphetamine, Adrafinil and Goguma (5 min at rest, `footprint`). Investigated and fixed in #265
  (`v2.0.2-rc.3`, checked on the MacBook the same day, see above); the measurements stay as the record:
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
  Until the growth is explained, public text does not call Sleep Steward "lightweight".
- 2026-12-12: **2.0.1 released** (build 230, after rc.1 to rc.3). Sparkle offered it to rc.3 on
  the MacBook and installed it; the daemon binary was the same as rc.3's (same cdhash), so no
  takeover. Its website job failed (environment `website` allowed `main` only, fixed with a `v*`
  tag rule), then ran: the site shows 2.0.1. A long hibernation on the MacBook (2 h 16 m, 13:35
  to 15:51) was consistent with `pmset -g log`; a journal copied in the 15 s after the wake does
  not show the power log's dates and causes yet (expected).
- 2026-12-07: ClamStop Lite 1.0.0 (build 81) still "Waiting for Review" since 2026-11-30; case
  with Apple App Review support: 103036158995 (contact form
  <https://developer.apple.com/contact/topic/SC1103/subtopic/select>). Follow up if no answer.
  2026-12-14: still "Waiting for Review" (the version history no longer shows dates), no reply to
  that case; follow-up sent, new case 103042876467. App Compliance lists missing China mainland
  items only (the country is excluded from availability). Do not cancel the submission.
- 2026-12-08: renamed to **Sleep Steward** (code, identifiers, docs, website; #166, #167; SwiftPM
  targets and folders, Sparkle feed, release workflow paths, ClamStop warning in this change). The
  Mac App Store edition keeps the name ClamStop Lite until Apple approves it.
  - Decided 2026-12-08: a separate app, no migration from ClamStop 1.x. Sleep Steward warns while
    ClamStop is installed (`FormerApp`); its feed is `sleepsteward-appcast.xml`, so ClamStop 1.x
    never offers it.
  - Ad-hoc test builds are named `2.0.0-adhoc.N` from the next one (rc.1 and rc.2 were local
    ad-hoc DMGs, never tagged); `rc` is kept for signed tags.
  - 2026-12-09: repository renamed to ChanOJ/SleepSteward (GitHub redirects git, web and release
    downloads); the former site's pages redirect from `ClamStop/` in ChanOJ.github.io (the Lite
    listing links to `ClamStop/help/` and `ClamStop/privacy/`); links updated in the app, the site,
    the docs, the Homebrew tap, mach73.eu and `ci-unstick.sh`.
  - Done 2026-12-10: Search Console (domain property `mach73.eu`: sitemap submitted, indexing
    requested for `/` and `/fr/`) and Bing (same) for `https://sleepsteward.mach73.eu/`.
    Reviewed 2026-12-17: Google indexes 41 pages of the `mach73.eu` domain (1 redirect, 0 duplicate
    canonical), the four guides are indexed; both sitemaps still showed "Couldn't fetch" with no
    read date although they answer 200 in valid XML, so they were resubmitted (also
    `chanoj.github.io/sitemap.xml`; `/ClamStop/sitemap.xml` removed). Bing read both sitemaps
    (42 and 10 URLs, Success) and the four guides were submitted. Check the Search Console sitemap
    status again at the 4-week review (2027-01-15).
  - 2026-12-17: Keyword Planner volumes (private SEO plan, §6.1) postponed: creating a Google Ads
    account from the owner's Google account goes through a Smart campaign tied to an unrelated
    Business Profile, with no Expert Mode link. Retry from a Google account without a Business
    Profile.
  - Left: `appstore-metadata.swift` once Lite is approved.
    Done 2026-12-10: local folder `~/Code/ClamStop` moved to `~/Code/SleepSteward` (worktrees
    repaired, `install.sh` run, `~/.vibe/local_projects.toml` updated, scheduled tasks' folder,
    prompts and titles updated); `~/Code/ClamStop-private` became `SleepSteward-private`. Stripe Payment Link renamed
    by the owner on 2026-12-08 (checked: "A voluntary tip for Sleep Steward, the free app.").
  - After Lite's approval: its name, `CLAMSTOP_EDITION`, `Resources/AppStore/ClamStop.entitlements`; show it again on the website (`LITE_ON_SALE` in ChanOJ/SleepSteward-site's `src/build.py`) and in `SECURITY.md` (commented out).
  - On the author's MacBook, ClamStop 1.1.0 and an ad-hoc Sleep Steward both run their daemon:
    uninstall one before the next lid tests.
- 2026-12-08: desktop Mac variant (design in [docs/architecture.md](docs/architecture.md)
  "Desktop Mac"): delayed hibernation after any sleep, Rules and Safety hidden, lid and battery
  settings hidden, texts naming the Mac, Mac mini 2.0.0-rc.2 bugs fixed (welcome, menu header,
  journal Battery column and Copy button, sleep report times, keychain warning, Sparkle keys at
  uninstall). Left: run [docs/test-plans/manual-desktop-mac-mini.md](docs/test-plans/manual-desktop-mac-mini.md)
  on `2.0.0-adhoc.4` (adhoc.3 passed on 2026-12-08 except the Mac name, fixed); ClamStop Lite on a desktop (decide after Lite's approval: 4 variants,
  full or Lite on a laptop or a desktop).
- Mac mini (2026-12-09): launchd refused the daemon (exit 78, "needs LWCR update") because older
  copies were in the Trash; emptying it fixed it (details in
  [docs/macos-behavior.md](docs/macos-behavior.md)). The app now shows that case and forgets
  stale copies; the welcome no longer lets hooks in before its choice; uninstall copies the
  restore command only on Copy Command. Left there: sections 3, 3b, the raised hand and 6 of the
  Mac mini plan on the signed 0.0.0 build (running); later, an install with an old copy in the
  Trash to see the note (manual-full "Old copy in the Trash"); on the MacBook the case did not
  happen (same daemon binary, the service started at once, 2026-12-09).
- Uninstall on the MacBook (2026-12-09): app to the Trash with no prompt, service, hooks, wakes,
  Library leftovers gone, `hibernatemode 3`; an empty preferences file (42 bytes) stays in
  ~/Library/Preferences (none on the Mac mini). Hooks arrive only at the welcome's Done.
- Sleep journal and raised hand badge (checked on the MacBook 2026-12-08): screen times match
  `pmset -g log`, Hibernate Now requested then cancelled is journaled, the Touch ID wake comes
  before the unlock, no app shows the hand all the time. The power button wake reads "Power
  button" (#185): Mac mini 2.0.1-rc.1 (2026-12-11) and MacBook rc.3 (2026-12-12).
- AI agents (research of 2026-12-08, [docs/research/ai-agents-2026-12.md](docs/research/ai-agents-2026-12.md)):
  hooks for Factory Droid, Qwen Code and Auggie (Claude Code-like formats), then Devin CLI, Junie,
  Kimi and goose; each needs a real payload first. Check what the Claude Code hook does when
  Continue CLI or Devin CLI runs it (no Claude Code process above it).
- Mac App Store edition: next build with the description and keywords of
  [docs/brand.md](docs/brand.md) section 8 (locked while 1.0.0 is in review). Same pass: the
  Lite subtitle (30 characters at most) should name both sides, e.g. "Awake or asleep, your
  choice" / "Allumé ou en veille, au choix".
- 2026-12-15: AlternativeTo listing, locked until AlternativeTo validates it. Then align it with
  [docs/brand.md](docs/brand.md) section 7: add the tags `external-monitor` and `ai-agents`
  (current tags: keep-mac-awake, hibernate, keep-awake, awake-when-lid-closed, Sleep Mode,
  clamshell-mode, power-management, open source; features: Ad-free, Works Offline, Dark Mode, Sits
  in the menu bar, Battery Saving; properties: Privacy focused, No registration required, No
  Tracking) and tick the feature "Lightweight" if AlternativeTo offers it (not among the current ones;
  only once 2.0.2 final is out). Add the listing to section 10 of brand.md (row "Directories").
- 2026-12-15: brand.md changed (#270). Done in the pull request that follows: the lead "sleeps or
  stays awake" in the About tagline (full edition, six languages) and the README lead, and "and it
  will stay free" dropped from the README summaries. Left: "lightweight" in the README summaries
  (with the 2.0.2 final: public text must not call the app lightweight until then); the Lite
  About tagline and the Lite subtitle (with Apple's approval); the website, which picks the new
  lead at the next release tag (rebuild ChanOJ/SleepSteward-site); the Homebrew cask `desc` and
  the GitHub description (one line, two lines; "let it sleep afterwards", "lightweight" in the
  two lines).
- 2026-12-08: OpenCode and Amp have JavaScript plugins only (no shell hook): a small plugin that
  reports working and done, like a hook, would beat watching their CPU (an agent mostly waits on
  the network).
- 2026-12-09: README shortened (centered top, install in the style of
  [hidden](https://github.com/consolelabs/hidden), short feature list), settings, command line and
  uninstall moved to `docs/user-guide.md`, building to `docs/building.md`. Done 2026-12-10: a
  README in each language of the app (`README.<lang>.md`, links at the top, like
  [opencode](https://github.com/anomalyco/opencode/)); a native-speaker reading of de, es, ja and
  zh-Hans is still open, as for the app. Left: an animated image like [clamshut](https://github.com/IshaanChamoli/clamshut)'s showing what Sleep
  Steward does (done 2026-12-10: the menu bar and open menu, then the settings, an animated PNG
  made by `scripts/menu-animation.sh` of ChanOJ/SleepSteward-site in six languages, for the README, the website and mach73.eu); the Mac App Store edition under Install (first, with its badge) once Apple approves it.

## Later

- 2026-12-20, custom shortcuts (2.1.0): tried by hand on the MacBook with rc.2 (AZERTY and
  Japanese input). When it ships, answer discussion 49 (show the text first).
- 2026-12-20, several accounts on the Mac mini, `2.1.0-rc.2` (286) over rc.1 (by DMG; the
  replaced app did not relaunch, as on the MacBook): steps 1-6 passed (no screen line on a
  switch, ⚠️ and "Uninstalling…" seen, B closed 4.6 s after the request, welcome "Step 1 of 1"),
  except B's preferences: cleared, then written back empty by cfprefsd 8 s after B quit. Fixed
  on `fix/rc2-minors` (wait for that write, then delete; limit 25 s). Minor: A's journal read
  "launched 2.1.0" without "updated" after the DMG install (manual launch).
- 2026-12-21, Mac mini, `2.1.0-rc.3` (287), step 5 re-run: B's and A's preferences files gone
  and still gone 30 s and 60 s later; B closed 13.4 s after the request. The uninstall took about
  20 s (B's cfprefsd wait, then A's): A now clears its domain first, so both waits overlap
  (#307, in 2.1.0); duration to measure at the next Mac mini run. Welcome after the
  reinstall read "Step 1 of 2" (rc.2: "1 of 1"): not a regression, the same 8.5 s
  `lsregister -dump` before registering ran in both; the owner clicked sooner this time.
- 2026-12-18, to test on the Mac mini (rarely used, so it sleeps for days): after a sleep of
  24 h or more, the "While your Mac slept" notification names the days ("Dec 12 at 9:20 AM - Dec
  18 at 1:12 PM"), and from 48 h it reads "6 d 4 h asleep" (owner's choice; not seen on a Mac yet).
- 2026-12-18, minors left by the screen lock row (branch `feature/lock-screen-setting-button`):
  `loadAwakeList` starts `sysadminctl` for nothing (about 15 ms every 5 s, only while "What Keeps
  My Mac Awake?" is open and the service does not answer); if
  `sysadminctl` exits non-zero when it prints "screenLock is off", the row shows no value instead
  of "Never" (the warning is still right). Check the last one on a Mac set to "Never".
- 2026-12-18, after 2.1.0 (the owner chose on 2026-12-21 to release without this report): check
  hybrid sleep on an Apple silicon desktop (Mac mini, Mac Studio).
  The owner handed a test script (`hybrid-sleep-test.sh`; results come back as
  `hybrid-sleep-report.txt`) to someone with one. Read the report for: whether `pmset -g` lists
  and can set `hibernatemode` (otherwise the 2.0.x desktop settings stay there by design), and the
  wake time without a power cut. If it wakes from disk slowly every time (laptops: about 18 s,
  password instead of Touch ID), hide hybrid sleep on Apple silicon desktops in a 2.1.x fix.
  Add the results to `docs/macos-behavior.md` ("Hybrid sleep on the Intel Mac mini" and a new
  Apple silicon section). Design: `docs/superpowers/specs/2026-12-18-desktop-hybrid-sleep-design.md`.
- 2026-12-18, known apps found by bundle identifier: the identifiers marked "web" in
  `docs/research/app-bundle-ids-2026-12.md` still accept the name. Read them on a Mac that has
  the app (Adobe apps, Final Cut Pro, Logic Pro, Compressor, DaVinci Resolve, Cinema 4D, MATLAB,
  VMware Fusion, DxO PhotoLab, Parallels Desktop, Backblaze, Unsloth Studio) and drop their
  `nameFallback`.
- 2026-12-24, last passing manual run on the MacBook (macOS 27, hibernatemode 3), only what changed
  since 2.1.0 (#313, #314, #315): ad-hoc build of `main` at 139ee46, 2.1.1 (298).
  - Lid open, "Immediately": Sleep Now, scheduled wake 60 s later, hibernated ("Wake from
    Hibernate"), `hibernatemode` back to 3, no scheduled wake left.
  - Lid open, 5 minutes: woken after about 1 min, no hibernation, no scheduled wake left; the plan
    was cancelled by an agent's work in a dark wake, not by the key.
  - "Do what macOS does", lid closed on the power adapter: awake while Claude Code worked, asleep
    about 100 s after its turn ended, no hibernation planned.
  - "Do what macOS does" with battery settings on "Sleep", on battery: the menu header reads "On
    battery: stops using the battery after 1 hour asleep".
  - Not run: the "Stay Awake ended" notice (`NoticeTests`), the signed build.
- 2026-12-20, previous passing manual run on the MacBook (owner's, macOS 27, hibernatemode 3): build
  `2.1.0-rc.2` (286), installed from the DMG over 2.0.2 (269). The replaced app did not relaunch
  by itself (opened by hand); the daemon took over at its first connection. Custom shortcut
  ⌃⌥⌘J recorded with Japanese input (Romaji) on, Sleep Now through it, sleep report at
  "Immediately" posted 21 s after the wake (it read "0 min asleep" for 23 s: fixed to "1 min").
  ⌃⌥⌘S first did nothing: LayoutKeeper holds it, and macOS gives another app's hot key the keys
  first, so the field never sees them. Lid closed with agents working stayed awake, then "no
  longer keeping awake" at the lid opening; the plain lid sleep was not run (another agent
  session worked; lid code unchanged on a portable since 2.0.2). Safety's screen lock row reads
  "After 5 seconds" as macOS; menu, diagnostics checked by snapshot. Japanese layouts checked
  offline on 264 layouts: input methods use the ASCII layout behind them; JIS 英数 and かな keys
  had no name (fixed).
- 2026-12-20, last passing manual run on the Mac mini (Intel 2018, macOS 15.8.4, hibernatemode 25),
  build `2.1.0-rc.1` (280), installed from the DMG over 2.0.2-rc.4 (264): takeover at the first
  launch, hybrid sleep on with the delay normalized to 0, Sleep Steward's own `hibernatemode`
  changes not journaled (a manual `pmset` one is), uninstall back to the original 25, welcome
  "Step 1 of 1", windows and texts on a desktop, agents switch, Hibernate Now with hybrid sleep
  off, Sleep Now with it on, the switch against a manual mode 3, and a real power cut during
  sleep (resumed, WakeTime 4.9 s). Store edition: `verify-appstore.sh` passed (this MacBook). Not
  run: About, App tab, badge contrast, section 4. The next run there starts from this build
  ([test-plans/README.md](docs/test-plans/README.md#run-only-what-changed)).
- 2026-12-18: several accounts on one Mac is built (branch `feature/multi-session`, spec
  `docs/superpowers/specs/2026-12-18-multi-session-design.md`). To run on a Mac with two accounts:
  the "Several accounts" module of `docs/test-plans/manual-full.md` (five steps).
- 2026-12-18, minors left by the several-accounts final review (`feature/multi-session`):
  - The close limit of an uninstall (25 s since 2.1.0) may still be shorter than a background
    session's poll if App Nap delays it; `SIGTERM` then leaves that account's hooks pointing to a
    deleted app. Remove the hooks on `SIGTERM`.
  - An app found dead at connect is journaled "Sleep Steward quit (unexpected)" without a
    "launched" before it.
  - A daemon restart during an update with two apps may journal two "launched" (tell a reconnect
    by the process start time).
  - `closeOtherApps` repeats the `mayControl` guard instead of going through `XPCServer.control`
    (its reply is deferred).
  - Two uninstalls at once overwrite `AppSessions.closingExcept`.
  - After `closeForUninstallElsewhere`, the status handling goes on (a harmless `setSettings`).
  - Two accounts changing the AI agents switch before a poll: the first app keeps its request and
    shows "on" while the service says off.
  - The `XPCProtocol.swift` comment names `closeOtherAppsLimit` (it is `CloseOtherApps.limit`); the
    confirmation says "another account" when several run the app.
  - Removing hooks has no `AgentHookRetry`: an unwritable file shows its error at each 20 s check.
- 2026-12-12, owner's request: a website FAQ question (ChanOJ/SleepSteward-site, six languages,
  from `docs/brand.md`): why the battery can read higher after a sleep or a hibernation on battery
  (macOS recalibrates its percentage after a rest; facts in `docs/macos-behavior.md`).
- 2026-12-10, MacBook rc.1: a Sleep Now that only became a dark wake (system sleep prevented)
  left "Went to sleep" in the journal: the wake came with `capabilities=9` (dark), then turned
  into a full wake that the daemon did not see, so the "no sleep since" check never ran for it.
- 2026-12-10, Mac mini rc.1: after Hibernate Now, the raw journal had a "sleep" with no cause 15 s
  before the real sleep, and a wake with no `darkWakes`; the window showed it right. Not looked into.
- 2026-12-10: website moved to its own repository, ChanOJ/SleepSteward-site, served by bunny.net
  since that day (same URLs, HTTP headers); this repository's GitHub Pages is unpublished. 2.0.1
  (2026-12-12) was the first release to start its Deploy through `SITE_TOKEN`. `SITE_TOKEN` (environment `website`) expires on 2027-12-10: regenerate it before then.
  Sleep Steward 2.0.0 links to `chanoj.github.io/SleepSteward/` (website, help, privacy): those
  pages redirect to the new host from ChanOJ.github.io (`SleepSteward/`) until 2.0.0 is gone.
- 2026-12-10: website search work (plan in the private notes, `plan-seo.md`). English first; the
  de, es, fr, ja and zh-Hans texts written for it (tab title, FAQ questions battery, agents,
  caffeinate, Macs) get one translation review at the end (owner's choice). 2026-12-10: custom
  domain `sleepsteward.mach73.eu`; since then in its own repository, ChanOJ/SleepSteward-site.
- Mac mini freeze (2026-12-09, `docs/macos-behavior.md` "Login window loop after a hibernation"):
  watch for it again; if it comes back, run the control test (Apple menu > Sleep in
  `hibernatemode 25`, keyboard wake) and, if macOS alone does it, say in the app or the user guide
  that a desktop Mac with FileVault may hang at the login window after hibernating, woken by a key.
- Deferred hibernations (lid, delay) unmount external disks too, network shares and disk images
  included; option "no hibernation while an external disk is mounted".
- Encrypted volume remount on macOS 15: DiskArbitration, DiskManagement and Disk Utility's
  keychain route not tried.
- Richer journal: sleep blocked and by whom, unclean boots, wake causes beyond `pmset -g log`.
- Chat apps (Claude's Chat tab, ChatGPT): check whether the app holds a sleep assertion during a
  long answer or a research; if it does, offer it as an AI app watched while the switch is on.
- Permission prompts may not pause an agent (not checked).
- Watched apps on the GPU (done 2026-12-08; an Ollama run alone kept the MacBook awake on
  2026-12-10, see "Tests not run yet"): see the GPU reason once (Ollama was always caught by its processor time first). The Intel Mac
  mini publishes `accumulatedGPUTime` (12 entries, 2026-12-08).
- Document the "Disk Not Ejected Properly" behavior in [docs/macos-behavior.md](docs/macos-behavior.md)
  if it is not there.
- Website wording leftovers: `features.*.text` fragments, `privacy.rights.text_html`.
- Optional security: a minimum app build in the XPC requirement (decided not for v1).
- 2026-12-10, MacBook: four sleep and "DarkWake from Hibernate" cycles in 40 s at 04:40 (cause
  "lid IOPortFeatureLDCM.measurement"), then a normal sleep; not looked into. The night before,
  `cloudd` (iCloud) kept the Mac awake from 02:35 to 04:40, not Sleep Steward.

## Tests not run yet

- Any Mac, 2.0.2, added 2026-12-18 (#268, in the 2.0.2 release notes; no record of a run): with
  sleep turned off by a command (`sudo pmset disablesleep 1`, then `sudo pmset disablesleep 0`),
  the menu shows "Sleep is disabled on this Mac (pmset disablesleep)", the icon is crossed out,
  Sleep Now and Hibernate Now are dimmed and their shortcuts do nothing; all back once it is
  undone. Only the preview (`--preview-disablesleep`) was planned, as F-MNU-7 of
  [docs/test-plans/full.md](docs/test-plans/full.md), which gives that ID to two checks: renumber
  one.
- MacBook, rc.5, added 2026-12-13 (#256, in candidates since rc.3; no record of a run): module
  "Windows over a full-screen app" of [docs/test-plans/manual-full.md](docs/test-plans/manual-full.md):
  Settings, the Sleep Journal and "What Keeps My Mac Awake?" open on a desktop Space (Settings
  checked with a local build only; rc.2 still opened it over the app).
- Next candidate (2.0.1-rc.2), added 2026-12-10, from the Mac mini's rc.1 report: with "Lock the
  screen when your Mac sleeps" on, Sleep Now journals "Sleep Now requested" before "Session
  locked", once; with the sleep report at 2 minutes, the notification's duration and times match
  the journal's "Woke up" line (the report now waits for `pmset -g log`, up to about a minute).
  On the MacBook too. rc.1 on the Mac mini (2026-12-10): sections 3, 3b, 6, the raised hand and the
  screen lock passed; the update from 2.0.0 took over the daemon by itself; "Old copy in the
  Trash" not run (the app was replaced in the Finder).
- MacBook, rc.1 (2026-12-10): installed over 2.0.0, the daemon took over by itself. Music pause
  and resume and the screen lock before Sleep Now passed, but on the power adapter with another
  session's `caffeinate -is` running, so the Mac never really slept (`docs/testing.md` "Test
  machines"). Left for 2026-12-11, without that `caffeinate`: a real sleep, then the power button
  wake reads "Power button" (#185), then the rc.2 checks above. The rc.1 order bug was seen there too
  ("Session locked" 21:38:29, "Sleep Now requested" 21:38:30).
  Passed the same evening (ModelsBenchmarks night run, 2026-12-10 21:49 to 2026-12-11 00:21, no
  `caffeinate`): the watched Ollama app kept the Mac awake on the power adapter, the daemon's
  "Watched apps at work" assertion held without a break, no sleep in `pmset -g log`.
- Mac mini (`hibernatemode 25`), night of 2026-12-10, rc.1: passed. The journal reads "Hibernated",
  the sleep report ends with "hibernated" (PR #218), and the power button wake reads "Power button"
  (#185). `hibernatemode` 25 and no Sleep Steward wake after the night. All Mac mini rc.1 checks are
  done.
- MacBook, rc.2 (2026-12-11) and rc.3 (2026-12-12): passed. Each installed over the previous
  candidate, the daemon took over by itself. "Sleep Now requested" comes before "Session locked"
  (five times); the sleep report's times match the journal; an idle sleep of 5 h 47 min kept
  "Inactivity" (the 3-hour read fixed in rc.2); the lid closed 1.9 s after Sleep Now's "will
  sleep" logged "lid closed while going to sleep" and scheduled the hibernation wake (rc.2
  scheduled none, 2026-12-11 16:27 to 17:33); a lid-closed sleep of 1 h 15 min hibernated after
  60 min and resumed from disk, `hibernatemode` back to 3; the power button wake reads "Power
  button" (Touch ID also unlocked the session). No Sleep Steward wake left.
- Next Mac mini test (rc.3 and 2.0.1 moved the will-sleep scheduling into `planHibernation`; the
  desktop tests cover it): a sleep still schedules the hibernation wake.
- rc.2, Mac mini, added 2026-12-11: after a night asleep, the idle sleep reads "Inactivity" at
  the time of `pmset -g log`'s "Idle Sleep", not at screen-off, and the sleep report shows the
  journal's duration. rc.1 and 2.0.0 left any sleep longer than 3 hours unread (the power log read
  looked only 3 hours back).
- In a future candidate on an Intel desktop Mac: encrypted disk unmount and remount, Hibernate
  Now Cancel, power button wake.
- `brew uninstall` from the tap (module "Hooks around a Homebrew removal" of
  [docs/test-plans/manual-full.md](docs/test-plans/manual-full.md)).
- Codex hooks module (needs the ChatGPT app); Vibe and Kiro: Esc, app renamed, Remove Hooks,
  subagent; caller checks for fast user switching; Open at login and language after a restart.
- No native reading of the German, Spanish, Japanese and Chinese texts.

## After Lite's approval

ClamStop Lite 1.0.0 (build 81) was submitted on 2026-11-30 with manual release; its review status
was still "Waiting for Review" on 2026-12-06 (a request to App Review support is open; do not cancel
the submission, it would go back to the end of the queue). Check App Store Connect before acting. Steps once approved: "After approval" in
[docs/app-store-edition.md](docs/app-store-edition.md). Publishing the site for the App Store link
also publishes what `main` describes: check what is released first.

- 2026-12-22, ClamStop Lite on a desktop, what the review found to do: the welcome asks the lid
  question with no card selected (`firstRunChoice` is `.agents` there); lid or MacBook wording in
  the Stay Awake footnote, the quit alert and the About tagline; General holds only the menu bar
  section; `StoreEffects` does not override `hasLid`; no `--desktop` shots in
  `docs/test-plans/lite.md`.

## AI agents (monthly check, [docs/routines/](docs/routines/))

- State after 2026-12-01: Codex, Mistral Vibe and Kiro CLI merged; Qoder CLI dropped by the owner.
  Open, proposed only: Grok Build (`grok`, `~/.grok/hooks/*.json`, rename "Cursor" in the UI);
  OpenCode V2 plugin (turn event names not documented). Vibe 3.2.0 changed no hook file or event.
- Each new client: the owner approves its design, then tests it for real on a free plan, guided
  one step at a time, before any code.

## Feature votes (GitHub Discussions "Ideas")

Announcement 41; 42 A3, 43 B6, 44 C6, 45 C8, 46 D3, 47 D5, 48 F3, 49 I1 (Sleep Now and Hibernate
Now shortcuts with custom keys ship in 2.1.0, answered there; a Stay Awake shortcut is still asked), 50 I2, 51 I3, 52 I4, 53
J4 (six languages ship; other languages asked), 144 end Stay Awake on Low Power Mode, 145 end Stay
Awake on fast user switching, 146 pre-release updates channel, 244 D4 (wake for scheduled jobs,
then sleep; report jobs missed while asleep). Other spec items not built: partial A2, A4, C1, C7
(OpenCode); low priority A6, A7, C9, F4, G1, H6 ([docs/functional-spec.md](docs/functional-spec.md)).
Pinning the announcement is manual; not confirmed done.

## Other

- Tests left from the code review of 2026-12-09 (full report in ChanOJ/ModelsBenchmarks,
  `code-review/2026-12-09-sleep-steward.md`). Done 2026-12-10: daemon tests (`FileStore` with
  damaged files, refused `XPCServer` calls), the hook's exit 0 for every agent, the
  `delayOverride` comment, the merges and deletions of the review's test assessment. An accepted
  `XPCServer` call stays untested (owner's decision of 2026-12-10, `docs/testing.md`).
- PrivacyInfo.xcprivacy: left as is (file timestamps are read only by the daemon, absent from
  Lite); revisit only if Apple flags it (ITMS-91053).
- Not confirmed by a test: the short webmail message in Gmail; sleep on a very hot Mac; a sleep
  report after a real 4 h sleep or a hibernation; the screen lock that must not happen with an
  external screen.
