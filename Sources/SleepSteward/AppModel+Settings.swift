import AppKit
import Foundation
import SleepStewardAppCore
import SleepStewardShared

/// Settings sent to the daemon as a whole `SleepStewardSettings`, rules, menu actions, agent hooks,
/// journal and first run.
extension AppModel {
    var settings: SleepStewardSettings { status?.settings ?? SleepStewardSettings() }
    var serviceRunning: Bool { serviceState == .running }

    /// Which tabs and settings show on this Mac, and which can be changed.
    var visibility: SettingsVisibility {
        SettingsVisibility(variant: Mac.variant, serviceState: serviceState, status: status,
                           menuBarIconShown: UserDefaults.standard.object(forKey: DefaultsKey.showMenuBarIcon) as? Bool ?? true)
    }

    /// Another app or a command set `pmset disablesleep`: macOS refuses every sleep, so Sleep Now
    /// and Hibernate Now are dimmed in the menu and their shortcuts do nothing.
    var sleepDisabledByOther: Bool { texts.sleepDisabledByOther }

    /// Sleep Now and Hibernate Now can work.
    var canSleepNow: Bool { texts.canSleepNow }

    /// Change some settings and send them all to the daemon.
    func changeSettings(_ change: (inout SleepStewardSettings) -> Void) {
        guard let current = status?.settings else { return }
        var next = current
        change(&next)
        guard next != current else { return }
        if Self.previewSettings {
            var preview = status
            preview?.settings = next
            if let preview { setPreviewStatus(preview) }
            return
        }
        update { try await $0.setSettings(next) }
    }

    // MARK: Rules (spec D1)

    func saveRuleDraft() {
        guard var rule = ruleDraft, rule.isValid else { return }
        ruleDraft = nil
        // Mac App Store edition: a closed Mac stays awake only with the adapter and a screen.
        if visibility.locksPowerAndScreen(for: rule.action) {
            rule.power = .adapter
            rule.display = .connected
        }
        changeSettings {
            if let index = $0.rules.firstIndex(where: { $0.id == rule.id }) {
                $0.rules[index] = rule
            } else {
                $0.rules.append(rule)
            }
        }
    }

    func setRule(_ rule: Rule, enabled: Bool) {
        changeSettings {
            guard let index = $0.rules.firstIndex(where: { $0.id == rule.id }) else { return }
            $0.rules[index].enabled = enabled
        }
    }

    func moveRule(_ rule: Rule, by offset: Int) {
        changeSettings {
            guard let index = $0.rules.firstIndex(where: { $0.id == rule.id }),
                  $0.rules.indices.contains(index + offset) else { return }
            $0.rules.swapAt(index, index + offset)
        }
    }

    func deleteRule(_ rule: Rule) {
        changeSettings { $0.rules.removeAll { $0.id == rule.id } }
    }

    // MARK: Menu actions

    func sleepNow() {
        guard canSleepNow else { return }
        // Dated when asked, before the screen locks (the daemon then does not journal it).
        if Edition.current == .full { client.journal(AppJournalEvent(kind: .sleepRequested, date: Date())) }
        update { try await $0.sleepNow() }
    }

    func hibernateNow() {
        update { try await $0.hibernateNow() }
    }

    /// "Hibernate Now" from the menu or ⇧⌃⌘S, after `HibernateConfirm`.
    func confirmHibernateNow() {
        guard !hibernateConfirmationShown else { return }  // the shortcut pressed again
        guard canSleepNow else { return }
        hibernateConfirmationShown = true
        defer { hibernateConfirmationShown = false }
        // Dated when asked, not at the end of the countdown (the daemon then does not journal it).
        if Edition.current == .full { client.journal(AppJournalEvent(kind: .hibernateRequested, date: Date())) }
        // The Store edition does not hibernate.
        let disks = Edition.current == .full ? ExternalDisks() : nil
        // An encrypted disk asks for the keychain while it is unmounted: warn before the first dialog.
        if let disks, disks.hasEncrypted { KeychainWarning.warnIfNeeded() }
        guard HibernateConfirm.run(disks: disks) else {
            client.journal(AppJournalEvent(kind: .hibernateCancelled))
            mountDisksAgain(disks)
            return
        }
        disksToMountAtWake = disks
        hibernateNow()
    }

    /// At wake, or after a cancelled "Hibernate Now": the disks it unmounted.
    func mountDisksAgain(_ disks: ExternalDisks? = nil) {
        guard let disks = disks ?? disksToMountAtWake else { return }
        if disks === disksToMountAtWake { disksToMountAtWake = nil }
        Task {
            let left = await disks.mountAgain { DiskMount.mount($0) }
            if !left.isEmpty { onDisksLeftUnmounted(left) }
        }
    }

    /// "Stay awake" (spec C1): `minutes` nil = until turned off.
    func startSession(minutes: Int?) {
        update { try await $0.startSession(seconds: Double((minutes ?? 0) * 60)) }
    }

    func startSession(until date: Date) {
        let seconds = date.timeIntervalSinceNow
        guard seconds > 0 else { return }
        update { try await $0.startSession(seconds: seconds) }
    }

    /// "+30 min" (spec C4): from the session's end, or a new half hour when it is over. The
    /// service sees it as a new session.
    func extendSession() {
        guard let until = SessionEnd.extended(status?.session, now: Date()) else { return }
        startSession(until: until)
    }

    func stopSession() {
        update { try await $0.stopSession() }
    }

    /// "Don't Sleep" in the battery warning.
    func waiveBatteryFloor() {
        update { try await $0.waiveBatteryFloor() }
    }

    /// Durations offered in the "Stay Awake" menu, in minutes.
    static let sessionDurations = [5, 10, 15, 30, 60, 120, 300, 480]

    /// "For 5 Minutes", "For 1 Hour", "For 2 Hours" (menu titles).
    static func durationTitle(_ minutes: Int) -> String {
        switch minutes {
        case 60: String(localized: "For 1 Hour")
        case let m where m % 60 == 0: String(localized: "For \(m / 60) Hours")
        case let m: String(localized: "For \(m) Minutes")
        }
    }

    static func nextFullHour(after date: Date = Date()) -> Date {
        let calendar = Calendar.current
        let hour = calendar.dateInterval(of: .hour, for: date)?.start ?? date
        return calendar.date(byAdding: .hour, value: 1, to: hour) ?? date.addingTimeInterval(3600)
    }

    // MARK: Agent hooks

    static let agentHookCheckInterval: TimeInterval = 20
    /// The Applications folders are listed for new AI apps at most this often, unless forced
    /// (`addMissingAIApps`): listing them every hook check cost a few milliseconds each time.
    static let aiAppCheckInterval: TimeInterval = 5 * 60

    /// - Parameter force: now, rather than at most every `agentHookCheckInterval` (an agent
    ///   installed meanwhile gets its hook within that time).
    func refreshAgentHooks(force: Bool = false) {
        // Previews keep their sample agents, whatever this Mac has.
        guard !Self.previewSettings else { return }
        // The sandbox does not reach the agents' settings.
        guard Edition.current.hasBackgroundService else { return }
        let now = Date()
        guard force || now.timeIntervalSince(lastAgentHookCheck) >= Self.agentHookCheckInterval else { return }
        lastAgentHookCheck = now
        var states: [AgentKind: AgentHookSettings.State] = [:]
        for target in AgentHookTarget.all {
            states[target.agent] = AgentHookInstaller.state(target)
        }
        if states != agentHookStates { agentHookStates = states }
        installMissingAgentHooks(states, force: force)
    }

    /// The switch stands for the hooks (owner's design, 2026-12-08), in every account (2026-12-18):
    /// while it is on, an agent installed later gets its hook too; once it is off (turned off in
    /// another account too), this account's hooks are removed (`AgentHookSync`).
    private func installMissingAgentHooks(_ states: [AgentKind: AgentHookSettings.State], force: Bool) {
        addMissingAIApps(force: force)
        _ = keepAwakeForAgentsNow  // forgets a request the service has caught up with
        let action = AgentHookSync.action(switchOn: status?.settings.keepAwakeForAgents,
                                          requested: requestedKeepAwakeForAgents, states: Array(states.values))
        guard action != .none, !uninstalling, !Self.previewSettings,
              !installingMissingHooks, mayChangeAgentHooksAlone else { return }
        // Once per check: a file that cannot be written is not retried in a loop.
        installingMissingHooks = true
        defer { installingMissingHooks = false }
        setAgentHooks(installed: action == .install, automatic: true)
    }

    /// Likewise for the AI apps without a hook: one installed later, or found on a Mac where the
    /// switch was on before 2.0 (only turning it on added them), is watched too.
    private func addMissingAIApps(force: Bool) {
        // Not while the switch's own change is on its way: these settings would be the old ones.
        guard let status, keepAwakeForAgentsNow, requestedKeepAwakeForAgents == nil, !uninstalling,
              !Self.previewSettings, mayChangeAgentHooksAlone else { return }
        let now = Date()
        guard force || now.timeIntervalSince(lastAIAppCheck) >= Self.aiAppCheckInterval else { return }
        lastAIAppCheck = now
        let missing = KnownApps.installed().filter(KnownApps.isAI).filter { app in
            !status.settings.watchedApps.contains { $0.watchesTheSame(as: app) }
        }
        guard !missing.isEmpty else { return }
        changeSettings { settings in
            for app in missing where !settings.watchedApps.contains(where: { $0.watchesTheSame(as: app) }) {
                settings.watchedApps.append(app)
            }
        }
    }

    /// "Stay awake while AI agents work": also installs or removes every agent's hook, and watches
    /// or forgets the AI apps that have no hook (Ollama, LM Studio, Aider…), found on this Mac.
    func setKeepAwakeForAgents(_ on: Bool) {
        let aiApps = switchAgentHooks(on)
        changeSettings {
            FirstRunSettings.setKeepAwakeForAgents(on, aiApps: aiApps, isAI: KnownApps.isAI, in: &$0)
        }
    }

    /// What the AI agents switch does outside the settings: remembers the request, adds or removes
    /// the hooks. Returns the AI apps to watch (none when off).
    private func switchAgentHooks(_ on: Bool) -> [WatchedApp] {
        requestedKeepAwakeForAgents = on
        setAgentHooks(installed: on)
        return on ? KnownApps.installed().filter(KnownApps.isAI) : []
    }

    /// The switch as the owner last set it: the service's settings lag behind a change.
    private var keepAwakeForAgentsNow: Bool {
        guard let current = status?.settings.keepAwakeForAgents else { return false }
        if let requested = requestedKeepAwakeForAgents {
            if requested != current { return requested }
            requestedKeepAwakeForAgents = nil
        }
        return current
    }

    /// Only an installed copy changes the agents' hooks on its own, and not before the first-run
    /// choice: the service starts with the switch on, and the Mac mini got its hooks while the
    /// welcome still asked (2026-12-09).
    private var mayChangeAgentHooksAlone: Bool {
        let bundle = Bundle.main.bundleURL
        return pendingFirstRun == nil && !welcomeIsOpen()
            && bundle.pathExtension == "app"
            && AgentHookTarget.mayRepointHooks(toAppAt: bundle.path, home: NSHomeDirectory())
    }

    /// At launch: hooks taken out while the app's file was replaced (`--suspend-agent-hooks`).
    func restoreSuspendedAgentHooks() {
        guard mayChangeAgentHooksAlone else { return }
        if AgentHookInstaller.restoreSuspended().contains(.codex) { setHeardFromCodex(false) }
    }

    /// Hooks pointing to another copy of Sleep Steward (the app moved or was replaced): fix them,
    /// from an installed copy only. Elsewhere, the settings window still offers to install.
    func updateOutdatedAgentHooks() {
        guard mayChangeAgentHooksAlone else { return }
        for target in AgentHookTarget.all where AgentHookInstaller.state(target) == .outdated {
            try? AgentHookInstaller.install(target)
            if target.agent == .codex { setHeardFromCodex(false) }
        }
    }

    /// A Codex session in the service's status shows that Codex runs the hook.
    func noteCodexSessions(in status: DaemonStatus) {
        let reported = (status.agents ?? []).contains { $0.agent == .codex }
        if !heardFromCodex, reported { setHeardFromCodex(true) }
    }

    private func setHeardFromCodex(_ heard: Bool) {
        heardFromCodex = heard
        UserDefaults.standard.set(heard, forKey: DefaultsKey.heardFromCodex)
    }

    var agentHooksInstalled: Bool {
        agentHookStates.values.contains(.installed)
    }

    var agentsFound: [AgentKind] {
        AgentKind.allCases.filter { (agentHookStates[$0] ?? .notFound) != .notFound }
    }

    /// Agents on this Mac that do not have the hook yet.
    var agentsMissingHooks: [AgentKind] {
        agentsFound.filter { agentHookStates[$0] != .installed }
    }

    /// Add Sleep Steward's hook to every agent found on this Mac, or remove it from every agent.
    /// - Parameter automatic: the periodic check, not the person: a file that failed is not tried
    ///   again (nor the error shown again) until it changes.
    func setAgentHooks(installed: Bool, automatic: Bool = false) {
        guard !Self.previewSettings else { return }
        AgentHookSuspension.forget(in: .standard)
        var failure: Error?
        // One agent's unreadable settings do not stop the others.
        for target in AgentHookTarget.all {
            // A hook added, changed or removed: Codex has to be trusted (again).
            if target.agent == .codex, !installed || AgentHookInstaller.state(target) != .installed {
                setHeardFromCodex(false)
            }
            do {
                if !installed {
                    try AgentHookInstaller.uninstall(target)
                } else if AgentHookInstaller.state(target) != .notFound {
                    let file = AgentHookInstaller.file(target)
                    if automatic, !agentHookRetry.shouldTry(file) { continue }
                    do {
                        try AgentHookInstaller.install(target)
                        agentHookRetry.succeeded(file)
                    } catch {
                        agentHookRetry.failed(file)
                        throw error
                    }
                }
            } catch {
                failure = error
            }
        }
        if let failure {
            errorMessage = String(localized: "The AI agent settings could not be changed: \(failure.localizedDescription)")
        }
        refreshAgentHooks(force: true)
    }

    // MARK: Journal

    func loadSleepLog() {
        guard !Self.previewSettings else { return }
        Task {
            if let events = try? await client.sleepLog() {
                sleepLog = events
            }
        }
    }

    // MARK: First run

    /// Send the first-run choices once the service answers (it may not run yet at the last step).
    func applyPendingFirstRun() {
        guard let result = pendingFirstRun, serviceRunning, let status else { return }
        pendingFirstRun = nil
        // Another account chose the Mac's settings meanwhile (or before this status came).
        guard FirstRunSettings.appliesChoices(to: status.settings, afterReset: firstRunAfterReset) else { return }
        let agents = result.choice == .agents
        let aiApps = switchAgentHooks(agents)
        // One change: the settings the service has now are the base of every change.
        changeSettings {
            FirstRunSettings.apply(keepAwakeForAgents: agents, enabled: result.choice != .macOS,
                                   hibernateDelayMinutes: result.hibernateDelayMinutes,
                                   screenRule: result.choice == .screen, aiApps: aiApps,
                                   isAI: KnownApps.isAI, to: &$0)
        }
    }
}

/// First-run screen 1 choice (spec section 5).
enum FirstRunChoice {
    /// Sleep with the lid closed, even with a screen plugged in; on a desktop Mac, sleep as usual.
    case sleep
    /// A rule: stay awake with an external screen, on battery too (within the Safety guards).
    case screen
    /// Stay awake while AI agents work (installs their hooks), then sleep.
    case agents
    /// Store edition only.
    case macOS
}

/// What the first-run assistant chose, applied once the background service answers
/// (`AppModel.pendingFirstRun`).
struct FirstRunResult {
    var choice: FirstRunChoice
    /// nil on a desktop Mac: the service chose hybrid sleep at takeover.
    var hibernateDelayMinutes: Int?
}

// MARK: Keyboard shortcuts

extension AppModel {
    /// A shortcut typed in the App tab, or nil to remove it. Returns why it was refused, or nil
    /// once saved (the old shortcut stays when refused).
    func setShortcut(_ action: Shortcuts.Action, _ shortcut: KeyShortcut?) -> String? {
        defer { shortcutsRevision += 1 }
        guard let shortcut else {
            Shortcuts.set(action, nil)
            return nil
        }
        if shortcut == Shortcuts.current(action) { return nil }
        // A hidden Hibernate Now (Store edition, hybrid sleep on) holds no keys.
        let hibernateInUse = visibility.shows(.hibernateShortcut)
        let other = action == .sleep ? (hibernateInUse ? Shortcuts.current(.hibernate) : nil) : Shortcuts.current(.sleep)
        switch KeyShortcut.validate(shortcut, other: other) {
        case .needsModifier: return String(localized: "Add ⌘, ⌃ or ⌥")
        case .sameAsOther:
            return action == .sleep ? String(localized: "Already used by Hibernate Now")
                : String(localized: "Already used by Sleep Now")
        case .accepted: break
        }
        // Sleep Steward's own shortcuts must not count as another app's.
        GlobalHotKeys.shared.suspend()
        let free = GlobalHotKeys.shared.canRegister(shortcut)
        GlobalHotKeys.shared.resume()
        guard free else { return String(localized: "Used by another app") }
        Shortcuts.set(action, shortcut)
        return nil
    }
}
