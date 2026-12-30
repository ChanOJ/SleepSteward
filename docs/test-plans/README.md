# Test plans

When each test runs, unit tests, CI and code scanning: [../testing.md](../testing.md).

## Run only what changed

A manual run covers only what changed since the last passing run on the same machine, never the
whole plan again. The owner has asked for this several times; do not ask them to re-test a step
whose area was not touched.

1. Find the last run of each step on this machine in the ledger, [manual-runs.md](manual-runs.md)
   ("no record": ask the owner, do not assume a full run).
2. List what changed since that build: `git diff --stat <that tag or commit> origin/main -- Sources scripts`.
3. Run the steps whose area is listed below, plus any step the diff clearly touches. Say which
   steps you skip and why (area untouched since the run of <date>, build <n>).
4. Anything the assistant can read alone (signature, daemon, diagnostics, `pmset`, assertions,
   journal) is run every time: it costs the owner nothing.
5. Update the ledger's lines (build, date, result) in the same pull request.

| Area changed (files) | Steps to run |
|---|---|
| `SystemPower.swift`, `PmsetOutput`, `PowerAssertions`, `Subprocess` (pmset reads and writes) | Sleep Now and Hibernate Now, `hibernatemode` read back; Apple menu Sleep greyed |
| `PowerController`, `DaemonService` restore, `AppModel.uninstall` | Uninstall (`pmset -g` as noted before the install) |
| `SleepPolicy`, `PowerController` (lid, hibernation delay) | Lid steps (portable only), delayed hibernation |
| `AgentHook*`, `AgentHookInstaller`, `AgentHookRetry` | AI agents switch; agent keeps the Mac awake |
| `BadgeRefresh`, `SleepStewardApp`, `StatusMenu`, `BadgeAnimator` | Menu bar icon and badge (owner's eyes) |
| `SettingsView`, `WelcomeView`, `FirstRunSettings`, texts | Windows and texts, first run (fresh install only) |
| `Journal*`, `SleepReport*`, notifications | Journal and sleep report, notifications |
| Updates (`SelfUpdate`, Sparkle, signing) | Install and update steps |
| `AppSessions`, `DaemonService` app set, `closeOtherApps`, `AgentHookSync` | Several accounts (two accounts, fast user switching) |

## Keep manual steps short

A step takes the owner 3 minutes at most, waits included. The owner has asked for this many times.
Before proposing a step, read the code it checks and look for the shortest way into the same path:

- another trigger that ends in the same code (a guard, a setting, a shorter delay);
- a simulated input: a hook event, or the thermal level below;
- what unit tests already cover (durations, clocks) is not timed again on a real Mac.

If no short way exists, say so and ask before planning the wait; never hand over a long wait as is.

**Safety guards in 2 minutes instead of 1 hour** ("Longest time to stay awake" is 1 hour at least).
The heat guard ends staying awake through the same code: with a Stay Awake session running, the
owner starts this command, closes the lid within 40 s and opens it 2 minutes later. It publishes
"very hot" for 45 s, then the level read at the start again, also after Ctrl-C or a closed Terminal
window; every app that follows the thermal level sees it.

```bash
sudo sh -c 'k=com.apple.system.thermalpressurelevel; l=$(notifyutil -g $k | cut -d" " -f2); trap "notifyutil -s $k $l -p $k" EXIT; trap "exit 130" INT TERM HUP; sleep 40; notifyutil -s $k 3 -p $k; sleep 45'
```

Conditions: external screen, power adapter, and "When you close the lid" on "Do what macOS does".
Otherwise the Mac sleeps when the guard ends, and the 45 s may wait until it wakes. Check after the
test that the level is back: `notifyutil -g com.apple.system.thermalpressurelevel`.

## UI test plans

Screenshot-based checks of every window, one plan per edition:

- [full.md](full.md): Sleep Steward, the Developer ID edition (website, background service).
- [lite.md](lite.md): Sleep Steward Lite, the Mac App Store edition (sandboxed, no background service).

Run them before a release, after a change to the UI or its texts, and after any change that
touches what one edition shows (`Edition.current`, `#if APPSTORE`). They catch texts that do not
match an edition's behavior, controls shown in the wrong edition, missing translations and
truncated or overlapping text. They cannot check behavior: see "Manual checklist" in each plan.

A pull request that changes a text or a setting shown also updates the reference files CI compares,
with `scripts/variant-references.sh update`: [../testing.md](../testing.md#variant-references).

### How to run

1. Capture the screenshots (builds the edition, about 5 minutes for the build and 5 for the
   images; nothing shows on screen, no permission is needed):

   ```bash
   scripts/ui-test.sh lite tmp/ui-test/lite
   ```

   `scripts/ui-test.sh full <folder>` for the full edition. `--no-build` reuses the app already in
   `dist/`; `--lang "en fr"` limits the languages. The images land in
   `<folder>/<lang>/<shot>-<appearance>.png`: every shot in English in light and dark, every shot
   in light in de, es, fr, ja and zh-Hans. The menu bar menu comes as text
   (`<shot>-<appearance>.txt` for each `menu*` shot, such as `menu-light.txt`): an open menu cannot be captured without Screen
   Recording. The build holds this Mac's architecture only (`NATIVE_ARCH=1`), so that it also
   works where a universal build asks for Xcode (an Intel Mac with the Command Line Tools).
   `<folder>/run.txt` names the edition, commit and
   version. The Lite images come from an ad-hoc build without the sandbox
   (`APPSTORE_SANDBOX=0 scripts/build-appstore.sh`): never submit it.

2. Review them. Another session on a cheaper model is enough. Prompt:

   > Run docs/test-plans/lite.md and report. The screenshots are in tmp/ui-test/lite
   > (capture them first with `scripts/ui-test.sh lite tmp/ui-test/lite` if the folder is
   > missing). Read each image the plan lists, check every MUST and MUST NOT, and the global checks
   > for every language. Change nothing in the repository.

   Use `full.md` and `full` for the full edition.

3. Report format: one table, one line per check ID, then the failures in a short list.

   | Check | Result | Screenshot | Note |
   |---|---|---|---|
   | L-GEN-1 | PASS | `en/general-light.png` | |
   | L-RED-2 | FAIL | `en/rule-editor-light.png` | Power shows "Battery", not "Power adapter" |
   | L-G-2 (de) | FAIL | `de/general-light.png` | "Im Batteriebetrieb beim Schließen des Deckels" value cut: "angeschlossenem…" |

   Result is PASS, FAIL or N/A (screenshot missing: say why). A FAIL names what was seen. When
   an expectation itself looks wrong (the app changed on purpose), report it as "plan outdated"
   rather than FAIL; the plan is then updated in the same pull request as the change.

### Writing checks

- The screenshots come from the development flags (`--preview-settings` and others, see
  `scripts/screenshots.sh` and `Sources/SleepSteward/AppDelegate+Development.swift`): sample settings,
  a running service (full edition), one working agent, sample journal and "What keeps my Mac
  awake" entries. Checks describe that sample state, not a fresh installation.
- Check meaning and presence, not exact wording, unless the wording is the point (edition name,
  a term from macOS). Translations are checked for truncation and untranslated English, not
  re-reviewed (see the `translation-review` skill for that).
- A new window or state gets a shot name in `scripts/screenshots.sh`, its name in
  `scripts/ui-test.sh` and a section in each plan where it shows.
