# Download counters

Only DMG downloads matter: GitHub also counts `.sha256`, appcast and other assets, which we ignore.
Per release, the versioned DMG and the fixed-name `SleepSteward.dmg` are summed. Pre-releases are
public too (not offered by Sparkle, but downloadable), so they are counted.

## History (daily)

`scripts/record-download-counts.sh` appends one row per public release to
`~/Library/Application Support/SleepSteward-downloads/history.csv` (`date,tag,prerelease,dmg_downloads`).
`--install` sets up a launchd agent on the owner's MacBook: daily at 12:00, and at wake-up if the Mac
was asleep then. It skips a day already recorded and retries for about two minutes while the network is
down. Counters are raw (our own downloads and bots included). `--uninstall` removes the agent.

## Own downloads, estimated on 2026-12-13 (not scripted)

A read of the archived sessions (`gh release download`, `curl`, `brew`, manual tests) found 9 own DMG
downloads of Sleep Steward 2.x. Not found: the Mac mini test sessions (0 to 8 more, other machine) and
any CI or Sparkle download. Bots and scanners are counted as public. A rough estimate, not a measure.

| Release | Raw | Own | Public (estimate) |
|---|---|---|---|
| 2.0.1 | 5 | 0 | 5 |
| 2.0.1-rc.3 | 2 | 1 | 1 |
| 2.0.1-rc.2 | 2 | 1 | 1 |
| 2.0.1-rc.1 | 3 | 1 (likely) | 2 |
| 2.0.0 | 18 | 1 | 17 |
| 2.0.0-rc.4 | 3 | 1 | 2 |
| 2.0.0-rc.3 | 5 | 2 | 3 |
| 2.0.0-rc.2 | 3 | 1 | 2 |
| 2.0.0-rc.1 | 3 | 1 | 2 |
| **2.x total** | **44** | **9** | **35** (27 to 35) |

ClamStop 1.1.0 (still published): 17 raw, 1 own, about 16 public.

## Deleted ClamStop releases

The 9 ClamStop releases before v1.1.0 were deleted from the Releases page on 2026-12-13 (tags kept).
Raw counters read just before (DMG assets only):

| Tag | DMG downloads |
|---|---|
| v1.1.0-rc.5 | 4 |
| v1.1.0-rc.4 | 4 |
| v1.1.0-rc.3 | 4 |
| v1.1.0-rc.2 | 4 |
| v1.1.0-rc.1 | 4 |
| v1.0.1-rc.2 | 4 |
| v1.0.1-rc.1 | 3 |
| v1.0.0 | 15 |
| v0.1.0 | 5 |
