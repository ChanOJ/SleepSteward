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
- 2026-12-12: **2.0.1 released** (build 230, after rc.1 to rc.3). Its website job failed (environment
  `website` allowed `main` only, fixed with a `v*` tag rule), then ran: the site shows 2.0.1.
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
  uninstall). Left: ClamStop Lite on a desktop (decide after Lite's approval: 4 variants, full or
  Lite on a laptop or a desktop).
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
  2026-12-10, [docs/test-plans/manual-runs.md](docs/test-plans/manual-runs.md)): see the GPU reason once (Ollama was always caught by its processor time first). The Intel Mac
  mini publishes `accumulatedGPUTime` (12 entries, 2026-12-08).
- Document the "Disk Not Ejected Properly" behavior in [docs/macos-behavior.md](docs/macos-behavior.md)
  if it is not there.
- Website wording leftovers: `features.*.text` fragments, `privacy.rights.text_html`.
- Optional security: a minimum app build in the XPC requirement (decided not for v1).
- 2026-12-10, MacBook: four sleep and "DarkWake from Hibernate" cycles in 40 s at 04:40 (cause
  "lid IOPortFeatureLDCM.measurement"), then a normal sleep; not looked into. The night before,
  `cloudd` (iCloud) kept the Mac awake from 02:35 to 04:40, not Sleep Steward.

## Tests not run yet

Records of manual runs (Mac, build, date, result) and the steps with no record:
[docs/test-plans/manual-runs.md](docs/test-plans/manual-runs.md). Only tests still wanted are here.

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
- Added 2026-12-06: no native reading of the German, Spanish, Japanese and Chinese texts.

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
  report after a real 4 h sleep; the screen lock that must not happen with an
  external screen.
