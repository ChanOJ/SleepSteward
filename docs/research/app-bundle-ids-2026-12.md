# Bundle identifiers of the known apps (research of 2026-12-18)

Why: `KnownApps` (`Sources/SleepSteward/WatchedAppsView.swift`) finds an app by the beginning of
its bundle name, which also takes other apps: "Amp" took Amphetamine, "Strata" would take Strata
Design 3D. An app is better found by its `CFBundleIdentifier` (`KnownAppBundle`, used by Strata
since 2026-12-18). Owner's decisions (2026-12-18): every desktop app gets its identifier; where the
identifier is not confirmed, the app is also found by its name when no bundle has the identifier
(name fallback), so a wrong identifier loses nothing. Compare identifiers by prefix: some carry a
version (`com.captureone.captureone16`, `com.adobe.PremierePro.25`).

Sources: **read** = read from the app itself on 2026-12-18 (installed on the owner's Mac, or
from its installer: DMG, package or archive opened, nothing installed); **repo** = the vendor's
source; **cask** = Homebrew cask (`quit:` or preference file name); **web** = forums or app
lists only, not confirmed.

| App | Identifier (prefix) | Source | Name fallback |
|---|---|---|---|
| AnythingLLM | `com.anythingllm` | read | no |
| Amp | `com.ampcode.amp.macos` | cask | no |
| Android Studio | `com.google.android.studio` (previews `...studio-EAP`) | cask | no |
| Arq | `com.haystacksoftware.Arq` | read | no |
| Backblaze | `com.backblaze.bzbmenu` (menu bar app; the installer fetches the client) | read (installer's launchd file) | yes |
| BigMoeOnEdge | `io.bigmoeonedge.desktop` | repo (`packaging/macos/make-app.sh`) | no |
| Blender | `org.blenderfoundation.blender` | read | no |
| Capture One | `com.captureone.captureone` (+ version; older `com.phaseone.captureone`) | read (`...captureone16`) | yes |
| Carbon Copy Cloner | `com.bombich.ccc` | cask | no |
| Cinema 4D | `net.maxon.cinema4d` | web | yes |
| Compressor | `com.apple.Compressor` or `com.apple.CompressorApp` | web, uncertain | yes |
| DaVinci Resolve | `com.blackmagic-design.DaVinciResolve`, Studio `...DaVinciResolveStudio` (its folder also holds other apps whose names begin the same way) | web | yes |
| Devin | `com.exafunction.windsurf` | cask | no |
| Docker | `com.docker.docker` | cask | no |
| Dropbox | `com.getdropbox.dropbox` | cask | no |
| DxO PhotoLab | `com.dxo.PhotoLab` (+ version) | web | yes |
| Final Cut Pro | `com.apple.FinalCut` (trial `com.apple.FinalCutTrial`, same prefix) | web | yes |
| goose | `com.electron.goose` | read | no |
| Google Drive | `com.google.drivefs` | read | no |
| HandBrake | `fr.handbrake.HandBrake` | read | no |
| Jan | `jan.ai.app` | cask | no |
| LM Studio | `ai.elementlabs.lmstudio` | cask | no |
| Lightroom | `com.adobe.lightroomCC` | web | yes |
| Lightroom Classic | `com.adobe.LightroomClassicCC7` | web, uncertain | yes |
| Logic Pro | `com.apple.logic10` | web | yes |
| MakeMKV | `com.makemkv.MakeMKV` | read | no |
| MATLAB | `com.mathworks.matlab` | web, uncertain | yes |
| Media Encoder | `com.adobe.ame.application` (+ version) | web, uncertain | yes |
| Msty Studio | `com.MstyStudio.app`, 1.x `app.msty.app` | cask | no |
| oMLX | `app.omlx` | repo (Xcode project) | no |
| Ollama | `com.electron.ollama` | repo (`app/darwin/Ollama.app/Contents/Info.plist`) | no |
| OneDrive | `com.microsoft.OneDrive` (App Store edition `com.microsoft.OneDrive-mac`, same prefix) | read | no |
| OpenCode | `ai.opencode.desktop` | read | no |
| Osaurus | `com.dinoki.osaurus` | cask | no |
| Parallels Desktop | `com.parallels.desktop.console` | to check (cask lists several `com.parallels.*`) | yes |
| Photoshop | `com.adobe.Photoshop` | web | yes |
| Premiere Pro | `com.adobe.PremierePro` (+ version) | web | yes |
| qBittorrent | `org.qbittorrent.qBittorrent` | cask | no |
| Shutter Encoder | `com.paulpacifico.shutterencoder` | read | no |
| Steam | `com.valvesoftware.steam` | cask | no |
| Strata | `ai.strata.desktop` | repo (`tauri.conf.json`) | no |
| SuperDuper! | `com.shirtpocket.SuperDuper` (+ major version: `...SuperDuper4`) | read | no |
| Transmission | `org.m0k.transmission` | read | no |
| Unity Hub | `com.unity3d.unityhub` | cask | no |
| Unsloth | `ai.unsloth.studio` | repo (`studio/src-tauri/tauri.conf.json`); the "Unsloth Studio.app" that `unsloth studio` installs was not read | yes |
| UTM | `com.utmapp.UTM` | cask | no |
| VMware Fusion | `com.vmware.fusion` | web, uncertain | yes |
| After Effects | `com.adobe.AfterEffects` | web | yes |

Not checked by reading the app: the Adobe apps (Creative Cloud account), Compressor (App Store
purchase), DaVinci Resolve (registration), Cinema 4D, MATLAB, VMware Fusion (vendor accounts),
DxO PhotoLab (e-mail for the trial), Final Cut Pro and Logic Pro (trial download not tried).
