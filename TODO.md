# To do

Open work. Design notes per feature live in [docs/architecture.md](docs/architecture.md); ideas
open to votes are on GitHub Discussions. Done work is in the release notes and the git history.

## Next release (2.1.1)

- 2026-12-24, **2.1.1-rc.1 published** (build 305, tag on 178358d), signed build installed and
  healthy on the MacBook (record in `docs/test-plans/manual-runs.md`).
- 2026-12-25, **2.1.1-rc.2 published** (build 308, tag on af1b8dd): it adds
  what the repository review of that day changed in the app (#325). On a desktop Mac, ⌘3 and ⌘4
  no longer open the hidden Rules and Safety tabs. Seven texts say what the code does (owner's
  choices, six languages; the de, es, ja and zh-Hans wordings have had no native-speaker reading):
  uninstall "restores the original sleep settings"; "Sleep when the Mac gets too hot"; agent
  messages "never kept or sent"; "Sleep Steward no longer keeps your Mac awake" when a guard lets
  go without a session; the battery notices ("was at N % or below", "below N % battery"); the
  Diagnostics footnote names all the report holds; the AI agents help says a task with no sign of
  work for 30 minutes counts as ended. The daemon's code is unchanged since rc.1.
- Left before the tag `v2.1.1`:
  - MacBook: rc.2 (build 308) installed by DMG over rc.1 and healthy on 2026-12-25 (record in
    `docs/test-plans/manual-runs.md`); changed texts read in six languages, except the end of the
    Diagnostics footnote and the uninstall confirmation. Left:
    - "Sleep Steward no longer keeps your Mac awake", never seen on a Mac: postponed on 2026-12-25
      until an external screen is at hand. Adapter and screen connected, "Do what macOS does",
      "Longest time to stay awake" 1 hour, a Stay Awake session until turned off, lid closed for a
      little over 1 hour; then put the settings back.
    - Optional (rewordings only, they do not hold the release): the low-battery hibernation notice
      (battery at 30 % or below, lid closed on the adapter, then unplug) and the warning before
      sleep (lid closed, a screen that does not power the Mac, battery less than 5 points above the
      limit, then unplug).
  - Mac mini, once the owner is home (from 2027-01-03): the candidate by DMG over the installed
    build (takeover by the new daemon), then only what 2.1.1 changes on a desktop: ⌘1 to ⌘5 in
    Settings, its texts (quit alert, delayed hibernation, Safety); the heat guard, off on
    desktops, is covered by unit tests.
  - "Release rules" of `docs/signing.md`: `scripts/screenshots.sh`, and the site's texts against
    the app. Three website strings still carry the former wordings, in six languages
    (ChanOJ/SleepSteward-site, `src/strings/`): `faq.service.a` and `faq.uninstall.step2_html`
    ("default sleep settings"), `guide.lid-closed.shot.alt` ("Sleep when the Mac gets hot").
  - The owner's OK for the tag.

  Owner's choices of 2026-12-24: quitting asks for confirmation only while Sleep Steward keeps the
  Mac awake (sparkles, hourglass or cup in the menu bar); "Do what macOS does" keeps its behavior
  (no delayed hibernation); no delayed hibernation on a desktop Mac.

## Open work

- AI agents (research of 2026-12-08, [docs/research/ai-agents-2026-12.md](docs/research/ai-agents-2026-12.md)):
  hooks for Factory Droid, Qwen Code and Auggie (Claude Code-like formats), then Devin CLI, Junie,
  Kimi and goose; each needs a real payload first. Check what the Claude Code hook does when
  Continue CLI or Devin CLI runs it (no Claude Code process above it).
- 2026-12-08: OpenCode and Amp have JavaScript plugins only (no shell hook): a small plugin that
  reports working and done, like a hook, would beat watching their CPU (an agent mostly waits on
  the network).
- 2026-12-15: AlternativeTo listing, locked until AlternativeTo validates it. Then align it with
  [docs/brand.md](docs/brand.md) section 7: add the tags `external-monitor` and `ai-agents`
  (current tags: keep-mac-awake, hibernate, keep-awake, awake-when-lid-closed, Sleep Mode,
  clamshell-mode, power-management, open source; features: Ad-free, Works Offline, Dark Mode, Sits
  in the menu bar, Battery Saving; properties: Privacy focused, No registration required, No
  Tracking) and tick the feature "Lightweight" if AlternativeTo offers it. Add the listing to
  section 10 of brand.md (row "Directories").
- 2026-12-15, surfaces not aligned with brand.md yet: the website, which picks the lead at the
  next release tag (rebuild ChanOJ/SleepSteward-site); the Homebrew cask `desc` and the GitHub
  description (one line, two lines; "let it sleep afterwards", "lightweight" in the two lines).
  The README summaries carry "lightweight" and the hybrid sleep line since 2026-12-25.
- Website (ChanOJ/SleepSteward-site): check the Search Console sitemap status at the 4-week review
  (2027-01-15; both sitemaps showed "Couldn't fetch" on 2026-12-17 and were resubmitted).
  Keyword Planner volumes (private SEO plan, §6.1): retry from a Google account without a
  Business Profile (2026-12-17). The de, es, fr, ja and zh-Hans search texts get one translation
  review at the end (owner's choice, 2026-12-10). `SITE_TOKEN` (environment `website`) expires on
  2027-12-10: regenerate it before then. Sleep Steward 2.0.0 links to
  `chanoj.github.io/SleepSteward/`: those pages redirect to the new host until 2.0.0 is gone.
- 2026-12-09, left from the code review of that day (`docs/reviews/2026-12-09-code-review.md`,
  "Still disagreed"): `.task(id:)` in place of `readsHealthFacts`; a code of conduct.
- 2026-12-25, owner's decisions the repository review left open:
  - The four finished plans of `docs/superpowers/plans/` (587 lines, shipped in 2.1.0, linked from
    nowhere, naming code that changed since): delete them (git keeps them) or keep them. Their
    two rulings files would move next to the specs.
  - `docs/reviews/2026-12-09-code-review.md` is linked only from the line above: keep it, or keep
    only its "Rejected by both" list.
  - Not looked into: on a desktop Mac, the development flag `--lid-macos` removes the menu header
    "Hybrid sleep: survives a power cut" while General stays the same
    (`Tests/VariantReferences/full-desktop.txt`); check whether a desktop can reach that state.

## Later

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
  - The confirmation says "another account" when several run the app.
  - Removing hooks has no `AgentHookRetry`: an unwritable file shows its error at each 20 s check.
- 2026-12-12, owner's request: a website FAQ question (ChanOJ/SleepSteward-site, six languages,
  from `docs/brand.md`): why the battery can read higher after a sleep or a hibernation on battery
  (macOS recalibrates its percentage after a rest; facts in `docs/macos-behavior.md`).
- 2026-12-10, MacBook rc.1: a Sleep Now that only became a dark wake (system sleep prevented)
  left "Went to sleep" in the journal: the wake came with `capabilities=9` (dark), then turned
  into a full wake that the daemon did not see, so the "no sleep since" check never ran for it.
- 2026-12-10, Mac mini rc.1: after Hibernate Now, the raw journal had a "sleep" with no cause 15 s
  before the real sleep, and a wake with no `darkWakes`; the window showed it right. Not looked into.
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
- Watched apps on the GPU: see the GPU reason once on a Mac (an Ollama run was always caught by
  its processor time first, 2026-12-10).
- Document the "Disk Not Ejected Properly" behavior in [docs/macos-behavior.md](docs/macos-behavior.md)
  if it is not there.
- Website wording leftovers: `features.*.text` fragments, `privacy.rights.text_html`.
- Optional security: a minimum app build in the XPC requirement (decided not for v1).
- 2026-12-10, MacBook: four sleep and "DarkWake from Hibernate" cycles in 40 s at 04:40 (cause
  "lid IOPortFeatureLDCM.measurement"), then a normal sleep; not looked into. The night before,
  `cloudd` (iCloud) kept the Mac awake from 02:35 to 04:40, not Sleep Steward.

- 2026-12-25, code tidying the repository review listed and left (none changes behavior for the
  person; those in `SleepStewardShared` or the daemon change the daemon):
  - The daemon and the Store edition repeat `battery()`, `rootDomainProperty`, `run(at:)`,
    `powerSourceChanged()`, the journal `record` rules, the 7-day session cap and the full-wake
    test (`SystemPower.swift`, `main.swift`, `StoreEffects.swift`, `StoreDaemonClient.swift`); the
    IOKit message constants are declared three times. One copy in `SleepStewardShared`.
  - `ServiceHealth` and `ServiceState` are the same six cases; `daemonStateFolder` (`AppModel`)
    repeats `FileStore.defaultDirectory`; `setEnabled` and `setHibernateDelay` double `setSettings`.
  - Four subprocess runners; `DiskMount`'s `diskutil` call has no timeout, and `SystemProbe.run`
    returns `DiagnosticsReport.LogUnavailable` for every command.
  - Logic in the untested app target: the journal row texts (`JournalView.swift`), the
    `audioPauser.shouldPause` decision (`SleepStewardApp.swift`). `JournalSeverity` is app-only
    but sits in `SleepStewardShared`.
  - Comments about ClamStop-era versions that no Sleep Steward install can come from ("files from
    0.1", "Since 1.1.0", "Versions up to 1.0.0": `Models.swift`, `SleepLog.swift`,
    `Persistence.swift`, daemon `main.swift`); the development flag lists in
    `AppDelegate+Development.swift` miss `--export-menu-header`, `--dump-menu`,
    `--hibernate-confirm` and `--dump-accessibility`.
  - `DefaultsKey.all` is removed key by key before the whole domain is; `journalAppVersion`
    (`StoreDaemonClient`) is outside it. Check an uninstall on a Mac before simplifying.
  - Tests: the unmount state machine of `ExternalDisks` and `GPUUsage.secondsByProcess()` have no
    test (they need a seam first); no Store-edition test run in CI; shell scripts are not linted;
    the Python helpers have no tests; coverage is not measured in CI.
  - CI captures eight desktop sections that cannot differ from the default one
    (`scripts/variant-references.sh`, lid action and power source on a Mac without a lid): keep
    them as a guard and say so, or drop them.
  - Release titles, the appcast title and the DMG volume are named "SleepSteward" (the executable),
    not "Sleep Steward"; `scripts/dmg-requirements.txt` has no update path (Dependabot watches
    Actions only).

## Tests not run yet

Records of manual runs (Mac, build, date, result) and the steps with no record:
[docs/test-plans/manual-runs.md](docs/test-plans/manual-runs.md). Only tests still wanted are here.

- Any Mac, 2.0.2, added 2026-12-18 (#268, in the 2.0.2 release notes; no record of a run): with
  sleep turned off by a command (`sudo pmset disablesleep 1`, then `sudo pmset disablesleep 0`),
  the menu shows "Sleep is disabled on this Mac (pmset disablesleep)", the icon is crossed out,
  Sleep Now and Hibernate Now are dimmed and their shortcuts do nothing; all back once it is
  undone. Only the preview (`--preview-disablesleep`) is planned, as F-MNU-8 of
  [docs/test-plans/full.md](docs/test-plans/full.md).
- MacBook, rc.5, added 2026-12-13 (#256, in candidates since rc.3; no record of a run): module
  "Windows over a full-screen app" of [docs/test-plans/manual-full.md](docs/test-plans/manual-full.md):
  Settings, the Sleep Journal and "What Keeps My Mac Awake?" open on a desktop Space (Settings
  checked with a local build only; rc.2 still opened it over the app).
- Mac mini, added 2026-12-10 and 2026-12-11 (2.0.1-rc.2 changes, passed on the MacBook): the sleep
  report's duration and times match the journal's "Woke up" line; after a night asleep, the idle
  sleep reads "Inactivity" at the time of `pmset -g log`'s "Idle Sleep", not at screen-off (rc.1 and
  2.0.0 left any sleep longer than 3 hours unread: the power log read looked only 3 hours back).
- Mac mini, added 2026-12-09: an install with an old copy in the Trash, to see the note (manual-full
  "Old copy in the Trash").
- Intel desktop Mac, added 2026-12-06: Hibernate Now Cancel with an encrypted disk, and the disk
  mounted again after the wake (the unmount passed on 2.0.2-rc.4, 2026-12-17).
- Added 2026-12-06: `brew uninstall` from the tap (module "Hooks around a Homebrew removal" of
  [docs/test-plans/manual-full.md](docs/test-plans/manual-full.md)).
- Added 2026-12-06: Codex hooks module (needs the ChatGPT app); Vibe and Kiro: Esc, app renamed,
  Remove Hooks, subagent; caller checks for fast user switching; Open at login and language after a
  restart.
- No native-speaker reading of the German, Spanish, Japanese and Chinese texts yet
  ([docs/localization.md](docs/localization.md) "Open points").
- Mac mini, added 2026-12-21: measure the two-account uninstall (about 14 s expected, 20 s in
  2.1.0-rc.3).
- Any Mac, added 2026-12-24: the "Sleep when inactive" row with macOS's "Prevent automatic
  sleeping" on (`sleep 0`), not checked on a Mac.

## Mac App Store edition (Sleep Steward Lite)

ClamStop Lite 1.0.0 (build 81) was approved and released on 2026-12-29, not announced. Its first update
carries the new name and the version of the full edition: 2.1.1, after the tag `v2.1.1` (the App
Store workflow takes its version from the latest tag). Steps:
[docs/app-store-edition.md](docs/app-store-edition.md), "Publication plan" from 4.

- App Store Connect: version 2.1.1 created and the name "Sleep Steward Lite" accepted on 2026-12-29.
  The owner updates the review notes when submitting.
- The texts of `docs/app-store-metadata.md` ("What's New" covers 1.0.0 to 2.1.1) and the Lite tagline
  have had no native reading in German, Spanish, Japanese and Chinese. The About tab was not looked
  at with the longer tagline (2026-12-29): check it in six languages.
- Core run of [docs/test-plans/manual-lite.md](docs/test-plans/manual-lite.md) with an external
  screen and the power adapter, before the upload. The renamed edition has not run on a real Mac
  yet (2026-12-29). Also look at what is new since 1.0.0: the raised hand, the Sleep Now shortcut,
  the sleep report.
- Website: the help and privacy pages say Sleep Steward Lite since 2026-12-29 (SleepSteward-site
  pull request 14, merged, not published). The 2.1.1 release runs **Deploy**: check both pages
  online before submitting, then rebuild and commit `site/` (the help introduction is the Lite
  tagline of the latest release).
- Order after the tag: "App Store" upload, then "App Store page" (it overwrites the texts of App
  Store Connect with those of `docs/app-store-metadata.md`), review notes, submission by the owner.
- Owner to decide (2026-12-29): keep or drop the line "ClamStop Lite is now Sleep Steward Lite" in
  "What's New", and the former name kept for search engines (`alternateName` and `llms.txt` of the
  website, mach73.eu). The `ClamStop/` redirects of ChanOJ.github.io stay at least until 2.1.1 is on
  sale: build 81 opens them.
- Once the update is on sale: `APP_STORE_URL` and `LITE_ON_SALE` in ChanOJ/SleepSteward-site's
  `src/build.py`, `SECURITY.md` (commented out), the README under Install (first, with its badge),
  mach73.eu. Publishing the site also publishes what its `main` describes: check what is released.
  The bug report template and `docs/user-guide.md` name Sleep Steward Lite already (short gap, accepted).
- 2026-12-22, Sleep Steward Lite on a desktop, what the review found to do: the welcome asks the lid
  question with no card selected (`firstRunChoice` is `.agents` there); lid or MacBook wording in
  the Stay Awake footnote, the quit alert and the About tagline; General holds only the menu bar
  section; `StoreEffects` does not override `hasLid`; no `--desktop` shots in
  `docs/test-plans/lite.md`.

- 2026-12-30, "Sleep report" with notifications off (both editions): after "Open Notification
  Settings…", the report turns on only once the app's window is active again. Allowing them and
  not coming back leaves it off without a word: read the permission again while waiting for it.
- 2026-12-30, after 2.1.1 (it changes the daemon): the daemon tells a full wake from one reading of
  "System Capabilities", which can come too early (`docs/macos-behavior.md`, "Lid, sleep and
  hibernation"). Never seen wrong there; Lite missed its wakes that way until 2.1.1.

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

- PrivacyInfo.xcprivacy: left as is (file timestamps are read only by the daemon, absent from
  Lite); revisit only if Apple flags it (ITMS-91053).
- Not confirmed by a test: the short webmail message in Gmail; sleep on a very hot Mac; a sleep
  report after a real 4 h sleep; the screen lock that must not happen with an
  external screen.
