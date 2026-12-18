import AppKit
import SwiftUI
import UniformTypeIdentifiers
import SleepStewardAppCore
import SleepStewardShared

/// Stay Awake: the apps and commands that keep the Mac awake while they work (spec C5).
struct WatchedAppsSection: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Section {
            OptionRow(title: "Stay awake while these apps work",
                      note: Mac.hasLid
                          ? "While one of them is busy, your Mac stays awake, even with the lid closed. It sleeps as usual about \(Int(AppTracker.gracePeriod)) seconds after they are all done, in case one starts again."
                          : "While one of them is busy, your Mac stays awake. It sleeps as usual about \(Int(AppTracker.gracePeriod)) seconds after they are all done, in case one starts again.") {
                Menu("Add App…") {
                    // The AI apps come with "Stay awake while AI agents work".
                    ForEach(model.knownApps.filter { known in
                        !KnownApps.isAI(known) && !model.settings.watchedApps.contains { $0.watchesTheSame(as: known) }
                    }) { app in
                        Button(app.name) { model.watch(app) }
                    }
                    Divider()
                    Button("Other App…") { model.chooseAppToWatch() }
                    Button("Command…") { model.askForCommandToWatch() }
                }
                .fixedSize()
            }
            ForEach(model.settings.watchedApps.filter { !KnownApps.isAI($0) }) { app in
                WatchedAppRow(model: model, app: app)
            }
        } footer: {
            Footnote(Mac.hasLid
                     ? "An app works when it keeps your Mac awake on its own or uses the processor or the GPU. With the lid closed, the guards of the Safety tab apply."
                     : "An app works when it keeps your Mac awake on its own or uses the processor or the GPU.")
        }
        .disabled(!model.serviceRunning || !model.settings.enabled)
        .onAppear { model.findKnownApps() }
    }
}

struct WatchedAppRow: View {
    @ObservedObject var model: AppModel
    let app: WatchedApp
    /// AI apps follow the agents switch: no button of their own.
    var removable = true

    var body: some View {
        HStack(spacing: 10) {
            icon
                .frame(width: 22, height: 22)
                .accessibilityHidden(true)
            Text(verbatim: app.name)
            Spacer(minLength: 8)
            if let state = model.status?.apps?.first(where: { $0.id == app.id })?.state {
                Text(title(state))
                    .foregroundStyle(state == .working || state == .finishing ? Color.accentColor : Color.secondary)
            }
            if removable {
                Button { model.stopWatching(app) } label: { Image(systemName: "minus.circle") }
                    .buttonStyle(.borderless)
                    .help("Remove from the list")
                    .accessibilityLabel(Text("Remove \(app.name) from the list"))
            }
        }
    }

    @ViewBuilder private var icon: some View {
        if let path = app.bundlePath, FileManager.default.fileExists(atPath: path) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                .resizable()
        } else {
            Image(systemName: "terminal")
                .foregroundStyle(.secondary)
        }
    }

    private func title(_ state: WatchedAppActivity.State) -> LocalizedStringKey {
        switch state {
        case .notRunning: "Not running"
        case .idle: "Idle"
        case .working: "Working now"
        case .finishing: "Finishing"
        }
    }
}

/// Apps and commands known for their long jobs, offered when they are on this Mac.
enum KnownApps {
    private struct Candidate {
        let name: String
        /// Beginning of the app bundle's name (Premiere Pro carries the year).
        var appName: String?
        /// A longer bundle name that belongs to another candidate (Lightroom Classic for Lightroom).
        var notAppName: String?
        /// The app's bundle identifiers (`docs/research/app-bundle-ids-2026-12.md`): they decide
        /// over the name, which other apps share (Amphetamine for Amp).
        var bundleIDs: [String] = []
        /// The identifiers are not confirmed on a real app: the name decides when no bundle has one.
        var nameFallback = false
        var executables: [String] = []
        /// Files whose presence shows the commands are installed.
        var commandFiles: [String] = []
        /// An AI app with no hook for its tasks: watched while "Stay awake while AI agents work"
        /// is on, and listed with the agents rather than offered under "Add App…".
        var ai = false
    }

    /// - Parameter folder: the tool's own folder in the home folder (`.opencode/bin`), if any.
    private static func commands(_ name: String, folder: String? = nil) -> [String] {
        (["/opt/homebrew/bin/", "/usr/local/bin/", NSHomeDirectory() + "/.local/bin/"]
            + (folder.map { [NSHomeDirectory() + "/\($0)/"] } ?? [])).map { $0 + name }
    }

    /// An AI coding agent or model runner without a hook Sleep Steward can use (yet): watched like
    /// an app (research of 2026-12-08, `docs/research/ai-agents-2026-12.md`).
    private static func ai(_ name: String, app: String? = nil, bundleIDs: [String] = [], nameFallback: Bool = false,
                           command: String? = nil, folder: String? = nil) -> Candidate {
        Candidate(name: name, appName: app, bundleIDs: bundleIDs, nameFallback: nameFallback, executables: command.map { [$0] } ?? [],
                  commandFiles: command.map { commands($0, folder: folder) } ?? [], ai: true)
    }

    private static let candidates: [Candidate] = [
        Candidate(name: "HandBrake", appName: "HandBrake", bundleIDs: ["fr.handbrake.HandBrake"], executables: ["HandBrakeCLI"],
                  commandFiles: commands("HandBrakeCLI")),
        Candidate(name: "Final Cut Pro", appName: "Final Cut Pro", bundleIDs: ["com.apple.FinalCut", "com.apple.FinalCutTrial"], nameFallback: true),
        Candidate(name: "Compressor", appName: "Compressor", bundleIDs: ["com.apple.Compressor", "com.apple.CompressorApp"], nameFallback: true),
        Candidate(name: "DaVinci Resolve", appName: "DaVinci Resolve", bundleIDs: ["com.blackmagic-design.DaVinciResolve", "com.blackmagic-design.DaVinciResolveStudio"], nameFallback: true),
        Candidate(name: "Premiere Pro", appName: "Adobe Premiere Pro", bundleIDs: ["com.adobe.PremierePro"], nameFallback: true),
        Candidate(name: "Blender", appName: "Blender", bundleIDs: ["org.blenderfoundation.blender"]),
        Candidate(name: "Capture One", appName: "Capture One", bundleIDs: ["com.captureone.captureone", "com.phaseone.captureone"], nameFallback: true),
        Candidate(name: "Lightroom Classic", appName: "Adobe Lightroom Classic", bundleIDs: ["com.adobe.LightroomClassicCC7"], nameFallback: true),
        Candidate(name: "Lightroom", appName: "Adobe Lightroom", notAppName: "Adobe Lightroom Classic", bundleIDs: ["com.adobe.lightroomCC"], nameFallback: true),
        // Long jobs of popular apps (research of 2026-12-09): Adobe apps carry the year in their
        // folder and bundle names, Capture One and MATLAB their version.
        Candidate(name: "Media Encoder", appName: "Adobe Media Encoder", bundleIDs: ["com.adobe.ame.application"], nameFallback: true),
        Candidate(name: "After Effects", appName: "Adobe After Effects", bundleIDs: ["com.adobe.AfterEffects"], nameFallback: true, executables: ["aerender"]),
        Candidate(name: "Photoshop", appName: "Adobe Photoshop", bundleIDs: ["com.adobe.Photoshop"], nameFallback: true),
        Candidate(name: "Cinema 4D", appName: "Cinema 4D", bundleIDs: ["net.maxon.cinema4d"], nameFallback: true),
        Candidate(name: "Shutter Encoder", appName: "Shutter Encoder", bundleIDs: ["com.paulpacifico.shutterencoder"]),
        Candidate(name: "DxO PhotoLab", appName: "DxO PhotoLab", bundleIDs: ["com.dxo.PhotoLab"], nameFallback: true),
        Candidate(name: "Logic Pro", appName: "Logic Pro", bundleIDs: ["com.apple.logic10"], nameFallback: true),
        Candidate(name: "MakeMKV", appName: "MakeMKV", bundleIDs: ["com.makemkv.MakeMKV"], executables: ["makemkvcon"]),
        Candidate(name: "Carbon Copy Cloner", appName: "Carbon Copy Cloner", bundleIDs: ["com.bombich.ccc"]),
        Candidate(name: "SuperDuper!", appName: "SuperDuper!", bundleIDs: ["com.shirtpocket.SuperDuper"]),
        Candidate(name: "Arq", appName: "Arq", bundleIDs: ["com.haystacksoftware.Arq"], executables: ["arqc"]),
        Candidate(name: "Backblaze", appName: "Backblaze", bundleIDs: ["com.backblaze.bzbmenu"], nameFallback: true),
        Candidate(name: "Dropbox", appName: "Dropbox", bundleIDs: ["com.getdropbox.dropbox"]),
        Candidate(name: "Google Drive", appName: "Google Drive", bundleIDs: ["com.google.drivefs"]),
        Candidate(name: "OneDrive", appName: "OneDrive", bundleIDs: ["com.microsoft.OneDrive", "com.microsoft.OneDrive-mac"]),
        Candidate(name: "Android Studio", appName: "Android Studio", bundleIDs: ["com.google.android.studio", "com.google.android.studio-EAP"]),
        Candidate(name: "Docker", appName: "Docker", bundleIDs: ["com.docker.docker"]),
        // The editors live deeper, in /Applications/Unity/Hub/Editor/<version>.
        Candidate(name: "Unity", appName: "Unity Hub", bundleIDs: ["com.unity3d.unityhub"], executables: ["Unity"]),
        Candidate(name: "MATLAB", appName: "MATLAB", bundleIDs: ["com.mathworks.matlab"], nameFallback: true),
        Candidate(name: "Parallels Desktop", appName: "Parallels Desktop", bundleIDs: ["com.parallels.desktop.console"], nameFallback: true),
        Candidate(name: "UTM", appName: "UTM", bundleIDs: ["com.utmapp.UTM"]),
        Candidate(name: "VMware Fusion", appName: "VMware Fusion", bundleIDs: ["com.vmware.fusion"], nameFallback: true),
        Candidate(name: "Steam", appName: "Steam", bundleIDs: ["com.valvesoftware.steam"]),
        Candidate(name: "Transmission", appName: "Transmission", bundleIDs: ["org.m0k.transmission"]),
        Candidate(name: "qBittorrent", appName: "qBittorrent", bundleIDs: ["org.qbittorrent.qBittorrent"]),
        // AI agents and model runners without a hook for the start of a task: followed like any
        // app. GPU runners barely use the processor (docs/research/watched-apps-gpu.md).
        Candidate(name: "Aider", executables: ["aider"], commandFiles: commands("aider"), ai: true),
        Candidate(name: "Ollama", appName: "Ollama", bundleIDs: ["com.electron.ollama"], executables: ["ollama"], commandFiles: commands("ollama"), ai: true),
        Candidate(name: "LM Studio", appName: "LM Studio", bundleIDs: ["ai.elementlabs.lmstudio"], ai: true),
        Candidate(name: "Jan", appName: "Jan", bundleIDs: ["jan.ai.app"], ai: true),
        Candidate(name: "llama.cpp", executables: ["llama-server", "llama-cli"], commandFiles: commands("llama-server"), ai: true),
        ai("OpenCode", app: "OpenCode", bundleIDs: ["ai.opencode.desktop"], command: "opencode", folder: ".opencode/bin"),
        // "Amp" also begins Amphetamine, a keep-awake app: found by its identifier.
        Candidate(name: "Amp", appName: "Amp", bundleIDs: ["com.ampcode.amp.macos"], executables: ["amp"],
                  commandFiles: commands("amp", folder: ".amp/bin"), ai: true),
        // The app only: a `goose` command can be the Go database migration tool.
        ai("goose", app: "Goose", bundleIDs: ["com.electron.goose"]),
        ai("Cline", command: "cline"),
        ai("Crush", command: "crush"),
        ai("Factory Droid", command: "droid"),
        ai("Qwen Code", command: "qwen"),
        ai("Auggie", command: "auggie"),
        ai("Devin", app: "Devin", bundleIDs: ["com.exafunction.windsurf"], command: "devin"),
        ai("MLX LM", command: "mlx_lm.server"),
        ai("Osaurus", app: "Osaurus", bundleIDs: ["com.dinoki.osaurus"], command: "osaurus"),
        ai("Msty Studio", app: "Msty", bundleIDs: ["com.MstyStudio.app", "app.msty.app"]),
        ai("AnythingLLM", app: "AnythingLLM", bundleIDs: ["com.anythingllm"]),
        // Checked on a Mac on 2026-12-18 (docs/research/ai-agents-2026-12.md): "Unsloth" also
        // matches "Unsloth Studio.app"; oMLX's server calls itself `omlx-server`; BigMoeOnEdge's
        // app starts `bmoe-server` from its own bundle.
        ai("Unsloth", app: "Unsloth", bundleIDs: ["ai.unsloth.studio"], nameFallback: true, command: "unsloth"),
        Candidate(name: "oMLX", appName: "oMLX", bundleIDs: ["app.omlx"], executables: ["omlx", "omlx-server"],
                  commandFiles: commands("omlx", folder: ".omlx/bin"), ai: true),
        // "Strata" is also Strata Design 3D, and a `strata` command can be another tool: the app by
        // its identifier (its processes and engines run from its bundle), the command-line install
        // by its folder and its Python module `strata_control` (the engine runs below it).
        Candidate(name: "Strata", appName: "Strata", bundleIDs: ["ai.strata.desktop"], executables: ["strata_control"],
                  commandFiles: [NSHomeDirectory() + "/.local/share/strata/terminal"], ai: true),
        Candidate(name: "BigMoeOnEdge", appName: "BigMoeOnEdge", bundleIDs: ["io.bigmoeonedge.desktop"], executables: ["bmoe-server", "bmoe-cli"],
                  commandFiles: commands("bmoe-server"), ai: true),
        Candidate(name: "ffmpeg", executables: ["ffmpeg"], commandFiles: commands("ffmpeg")),
        Candidate(name: "yt-dlp", executables: ["yt-dlp"], commandFiles: commands("yt-dlp")),
        Candidate(name: "rsync", executables: ["rsync"], commandFiles: commands("rsync")),
        Candidate(name: "rclone", executables: ["rclone"], commandFiles: commands("rclone")),
        Candidate(name: "restic", executables: ["restic"], commandFiles: commands("restic")),
        Candidate(name: "BorgBackup", executables: ["borg"], commandFiles: commands("borg")),
        Candidate(name: String(localized: "Xcode Builds"), executables: ["xcodebuild", "SWBBuildService", "XCBBuildService", "swift-build"],
                  commandFiles: ["/Applications/Xcode.app", "/Library/Developer/CommandLineTools/usr/bin/swift-build"]),
    ]

    private static let aiNames = Set(candidates.filter(\.ai).map(\.name))

    /// One of the AI apps handled by "Stay awake while AI agents work".
    static func isAI(_ app: WatchedApp) -> Bool { aiNames.contains(app.name) }

    /// The candidates found in the Applications folders (and one folder below) or as commands.
    static func installed() -> [WatchedApp] {
        let fm = FileManager.default
        var bundles: [URL] = []
        for root in [URL(fileURLWithPath: "/Applications"), fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications")] {
            for item in (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? [] {
                if item.pathExtension == "app" {
                    bundles.append(item)
                } else {
                    bundles += ((try? fm.contentsOfDirectory(at: item, includingPropertiesForKeys: nil)) ?? [])
                        .filter { $0.pathExtension == "app" }
                }
            }
        }
        let found = bundles.map {
            KnownAppBundle.Found(name: $0.deletingPathExtension().lastPathComponent,
                                 identifier: Bundle(url: $0)?.bundleIdentifier)
        }
        return candidates.compactMap { candidate in
            let bundle = candidate.appName.flatMap { name in
                KnownAppBundle.find(in: found, appName: name, notAppName: candidate.notAppName,
                                    identifiers: candidate.bundleIDs, nameFallback: candidate.nameFallback)
                    .map { bundles[$0] }
            }
            guard bundle != nil || candidate.commandFiles.contains(where: fm.fileExists) else { return nil }
            return WatchedApp(name: candidate.name, bundlePath: bundle?.path, executables: candidate.executables)
        }
    }
}

extension AppModel {
    func findKnownApps() {
        let found = KnownApps.installed()
        // Keep the identifiers: the menu compares what is watched, not them.
        if !found.elementsEqual(knownApps, by: { $0.watchesTheSame(as: $1) }) { knownApps = found }
    }

    func watch(_ app: WatchedApp) {
        changeSettings {
            guard !$0.watchedApps.contains(where: { $0.watchesTheSame(as: app) }) else { return }
            $0.watchedApps.append(app)
        }
    }

    func stopWatching(_ app: WatchedApp) {
        changeSettings { $0.watchedApps.removeAll { $0.id == app.id } }
    }

    func chooseAppToWatch() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.prompt = String(localized: "Add")
        panel.message = String(localized: "Choose an app. Your Mac stays awake while it works.")
        NSApp.activate()
        guard panel.runModal() == .OK, let url = panel.url?.resolvingSymlinksInPath() else { return }
        watch(WatchedApp(name: url.deletingPathExtension().lastPathComponent, bundlePath: url.path))
    }

    /// A command is recognised by the name of its program.
    func askForCommandToWatch() {
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        field.placeholderString = "rsync"
        field.setAccessibilityLabel(String(localized: "Name of the program"))
        let alert = NSAlert()
        alert.messageText = String(localized: "Add a command")
        alert.informativeText = String(localized: "Type the name of the program, as in Terminal. Your Mac stays awake while it works.")
        alert.accessoryView = field
        alert.addButton(withTitle: String(localized: "Add"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        alert.window.initialFirstResponder = field
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let name = (field.stringValue.trimmingCharacters(in: .whitespaces) as NSString).lastPathComponent
        guard !name.isEmpty, name != "/" else { return }
        watch(WatchedApp(name: name, executables: [name]))
    }
}
