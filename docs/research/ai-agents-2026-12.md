# AI agents and model runners on macOS (research of 2026-12-08)

Which AI tools Sleep Steward should know, and how: (A) a hook the tool runs on task events, like
the agents already supported (`AgentHookTarget.all`), or (B) a watched app (`KnownApps` with `ai`,
`Sources/SleepSteward/WatchedAppsView.swift`). Read from official docs, installer scripts, source
and the Homebrew cask API; no real payload was seen. Check again before implementing a hook.

## Hooks worth adding (A)

| Tool | Command / app | Hook file and events |
|---|---|---|
| Factory Droid | `droid` (`~/.local/bin`) | `~/.factory/settings.json` `hooks`, Claude Code format (SessionStart, UserPromptSubmit, Stop, SessionEnd); JSON on stdin |
| Qwen Code | `qwen` (npm, brew) | `~/.qwen/settings.json` `hooks` (Gemini CLI lineage): UserPromptSubmit, Stop, SessionStart, SessionEnd |
| Auggie (Augment) | `auggie` (npm) | `~/.augment/settings.json` `hooks`: SessionStart, SessionEnd, Stop, PromptSubmit; shared with Augment's IDE extensions |
| Devin CLI | `devin` (cask `devin-cli`) | `~/.config/devin/config.json` `hooks`; also reads `~/.claude/settings.json` by default |
| Junie CLI | probably `junie` (not checked) | `~/.junie/config.json` `hooks`; Stop does not fire on chat tasks |
| Kimi Code CLI | `kimi` | `~/.kimi-code/config.toml` `[[hooks]]`: TurnStarted, Stop, SessionStart, SessionEnd, SessionHeartbeat |
| goose | `Goose.app`, `goose` | plugin `~/.agents/plugins/<name>/hooks/hooks.json`; unknown whether the desktop app runs it |

Droid, Qwen Code and Auggie are close to the Claude Code format: the cheapest first.

Continue CLI (`cn`) and Devin CLI run the hooks of `~/.claude/settings.json`: Sleep Steward's Claude
Code hook fires from them with no Claude Code process above it (to check: process anchor,
`ProcessTable.agentKind`, and `hookReply`).

## Watched apps (B), added in 2.0.0

Commands (in `/opt/homebrew/bin`, `/usr/local/bin`, `~/.local/bin`, or their own folder):
`opencode` (`~/.opencode/bin`), `amp` (`~/.amp/bin`), `cline`, `crush`, `droid`, `qwen`, `auggie`,
`devin`, `mlx_lm.server`, `osaurus`. Apps: OpenCode, Amp, Goose, Devin (formerly Windsurf), Osaurus,
Msty Studio (`MstyStudio.app`, 1.x `Msty.app`), AnythingLLM. Already there: Aider, Ollama, LM
Studio, Jan, llama.cpp.

OpenCode and Amp have JavaScript plugins only (no shell hook); Cline moved to SDK plugins; Crush
has only `PreToolUse`. A coding agent waits on the network most of the time: watched by its CPU
use, it often looks idle. Model runners work on the GPU (`watched-apps-gpu.md`).

## Model runners added on 2026-12-18 (B)

Asked by the owner; read from each project's README and install docs.

| Tool | App | Command (where) | Notes |
|---|---|---|---|
| Unsloth | `Unsloth.app` (cask `unsloth`), `~/Applications/Unsloth Studio.app` | `unsloth` (`~/.local/bin`) | runs llama.cpp (`llama-server`), MLX on Apple silicon |
| oMLX | `oMLX.app` (menu bar) | `omlx` (`~/.omlx/bin`, Homebrew) | MLX server, Apple silicon, macOS 15+ |
| Strata | `Strata.app` | `strata` (`~/.local/bin`) | Apple silicon, macOS 15+; engine `strata`, `strata-vision` |
| BigMoeOnEdge | `BigMoeOnEdge.app` | `bmoe-server`, `bmoe-cli` (`~/.local/bin`) | llama.cpp based; the app starts `bmoe-server` from its bundle |

Seen on an M5 Pro (macOS 27.3) on 2026-12-18, latest releases:

- Unsloth 0.1.934-beta (cask): `Unsloth.app` (`unsloth-studio`) starts the Studio server, Python
  running `~/.unsloth/studio/unsloth_studio/bin/unsloth` (port 8888); the model runs in a
  `multiprocessing` child of it. Seen through the app (descendants) and through the script name.
- oMLX 0.8.6: the server is the bundle's own Python (`oMLX.app/Contents/Resources/Python/...`)
  that renames itself `omlx-server` (its arguments read `omlx-server`): seen through the bundle;
  a Homebrew install runs Homebrew's Python, hence `omlx-server` in `ProcessTable.processTitles`.
  96 % of a core while answering (Qwen3 0.6B).
- Strata 0.2.34: `Strata.app` (`strata-desktop`) starts Node, then Python; on first launch it
  copies its engine to `~/.local/share/strata/components/engine/<version>/strata` (also in the
  bundle). "Strata" is also Strata Design 3D (a 3D app) and a `strata` command can be another
  tool: the app is recognized by its identifier `ai.strata.desktop` (`tauri.conf.json`), never
  by the name `strata`. With Inkling-2-Mini SQ-10 (10.5 GB, the smallest; models go to
  `~/Documents/Strata/Models`): the app's Python runtime (`strata_control.runtime`) is detached
  (parent launchd) but runs the bundle's Python, so it is seen through the bundle; its child runs
  the engine `~/.local/share/strata/components/shapes/inkling2/engine/<version>/strata-inkling`
  (each model shape has its engine binary). 99 % of a core and 89 % of the GPU while answering;
  the model fits in memory, no SSD streaming.
- Strata from the command line (`install.sh` of the release, then `strata launch`): its own Python
  in `~/.local/share/strata/terminal/<version>/python` runs `-m strata_control.runtime` (detached),
  then `-m serve.server`, then the engine `strata-inkling`: recognized by the module
  `strata_control` (a name no other tool uses) and found from `~/.local/share/strata/terminal`.
  101 % of a core and about 90 % of the GPU while answering.
- Offload to the SSD (the point of Strata and BigMoeOnEdge: models bigger than memory): with
  BigMoeOnEdge, Qwen3-30B-A3B UD-IQ1_S (9 GB), `--moe-stream --cache-mb 1500` (expert streaming
  with `O_DIRECT`), it read 63 GB of experts for 400 tokens (about 3 GB/s, 12 tokens/s) and used
  150 to 970 % of a core on the CPU path (no GPU): waiting on the SSD does not make it look idle.
- BigMoeOnEdge 0.57.1: ad hoc signed, not notarized. `bmoe-server` is in
  `BigMoeOnEdge.app/Contents/MacOS`; run with Qwen3 0.6B (GGUF), it used about 25 % of a core
  plus the GPU while answering, and `GET /slots` said `is_processing: true`.
- Unsloth Studio from the command line (`unsloth studio`, installed by the app's `install.sh`):
  Python running the script `~/.local/bin/unsloth`, seen through the script name.
- oMLX from Homebrew (`jundot/omlx`, a tap Homebrew asks to trust): the server runs Homebrew's
  Python (`.../Python.app/Contents/MacOS/Python`), its arguments rewritten to `omlx-server` and
  empty ones; 95 % of a core while answering.

Hooks: none of the four runs a command on request start or end (READMEs, docs and source read
2026-12-18). Each has a local busy signal a later version could poll, often behind an API key:
oMLX `GET /api/status` (`active_requests`), Strata and BigMoeOnEdge `GET /slots` (`is_processing`,
llama.cpp's shape; BigMoeOnEdge also `GET /api/events`, SSE), Unsloth
`GET /api/inference/monitor` (`status: "generating"`). Watching the process is enough for now.

## Left out

Warp, Zed, Trae, Qoder (general apps: their CPU use is not agent work); Roo Code and Kilo Code
(extensions inside an editor); Open WebUI (a front end: the work runs in Ollama or llama.cpp);
GPT4All (no release since early 2025); Cherry Studio (mostly a cloud client). npm global commands
land where the person's Node puts them (nvm, fnm): not searched.
