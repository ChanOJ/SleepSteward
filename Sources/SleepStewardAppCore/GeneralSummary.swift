import Foundation
import SleepStewardShared

extension StatusText {
    /// The live sentence at the top of the General tab (spec section 5).
    public var summary: String {
        guard serviceRunning, let status else { return statusLine }
        if !variant.hasLid { return desktopSummary(status.settings) }
        let s = status.settings
        let plan = status.lidPlan
        let action = plan?.action ?? .sleep
        var parts: [String] = []
        if plan?.rule != nil { parts.append(String(localized: "A rule applies now.")) }
        switch action {
        case .sleep:
            parts.append(usesBatterySettings
                ? String(localized: "On battery, when you close the lid, your Mac goes to sleep, even with a screen plugged in.")
                : String(localized: "When you close the lid, your Mac goes to sleep, even with a screen plugged in."))
            switch plan?.hibernateDelayMinutes ?? s.hibernateDelayMinutes {
            case ..<0: break
            case 0: parts.append(String(localized: "Right away, it stops using the battery completely (hibernation)."))
            case 60: parts.append(String(localized: "After 1 hour asleep, it stops using the battery completely (hibernation)."))
            case let m where m % 60 == 0:
                parts.append(String(localized: "After \(m / 60) hours asleep, it stops using the battery completely (hibernation)."))
            case let m: parts.append(String(localized: "After \(m) minutes asleep, it stops using the battery completely (hibernation)."))
            }
        case .stayAwake:
            parts.append(String(localized: "When you close the lid, your Mac stays awake."))
        case .macOS:
            parts.append(usesBatterySettings
                ? String(localized: "On battery, when you close the lid, macOS decides.")
                : String(localized: "When you close the lid, macOS decides."))
        }
        if action != .stayAwake {
            // Work wins over "Do what macOS does" too (2026-12-22). "Sleep when the power adapter
            // is unplugged" (Safety) limits all of these to the adapter.
            if let sentence = workSentence(s, adapterOnly: s.onlyWhileCharging) { parts.append(sentence) }
        }
        if !variant.hasBackgroundService, action != .macOS {
            // Without a root service, macOS sleeps a closed Mac on its own unless both are plugged in.
            parts.append(String(localized: "Stay Awake and rules keep it awake with the lid closed only with the power adapter and an external screen plugged in."))
        }
        return Self.joinedSentences(parts)
    }

    /// "While AI agents or your chosen apps work, it stays awake." for what is on in `s`, nil when
    /// neither is; `adapterOnly` adds that the lid closed holds only on the power adapter.
    private func workSentence(_ s: SleepStewardSettings, adapterOnly: Bool) -> String? {
        switch (s.keepAwakeForAgents && agentHooksInstalled, !s.watchedApps.isEmpty) {
        case (true, true): adapterOnly
            ? String(localized: "While AI agents or your chosen apps work, it stays awake; with the lid closed, only on the power adapter.")
            : String(localized: "While AI agents or your chosen apps work, it stays awake.")
        case (true, false): adapterOnly
            ? String(localized: "While AI agents work, it stays awake; with the lid closed, only on the power adapter.")
            : String(localized: "While AI agents work, it stays awake.")
        case (false, true): adapterOnly
            ? String(localized: "While your chosen apps work, it stays awake; with the lid closed, only on the power adapter.")
            : String(localized: "While your chosen apps work, it stays awake.")
        case (false, false): nil
        }
    }

    /// Whole translated sentences, one space apart; none after a Chinese or Japanese full stop.
    static func joinedSentences(_ sentences: [String]) -> String {
        sentences.reduce(into: "") { text, sentence in
            if !text.isEmpty, !text.hasSuffix("。") { text += " " }
            text += sentence
        }
    }

    /// `summary` on a desktop Mac: no lid, no battery, no rules.
    private func desktopSummary(_ s: SleepStewardSettings) -> String {
        var parts = [String(localized: "Your \(variant.macName) sleeps when its screen turns off.")]
        if HybridSleep.isAvailable(hasLid: variant.hasLid, status: status) {
            if HybridSleep.isChosen(hasLid: variant.hasLid, status: status) {
                parts.append(String(localized: "With hybrid sleep, it also saves its memory to disk, so your work survives a power cut."))
            }
        } else {
            switch s.hibernateDelayMinutes {
            case ...0: break
            case 60: parts.append(String(localized: "After 1 hour asleep, it saves its memory to disk and turns itself off (hibernation)."))
            case let m where m % 60 == 0:
                parts.append(String(localized: "After \(m / 60) hours asleep, it saves its memory to disk and turns itself off (hibernation)."))
            case let m:
                parts.append(String(localized: "After \(m) minutes asleep, it saves its memory to disk and turns itself off (hibernation)."))
            }
        }
        if let sentence = workSentence(s, adapterOnly: false) { parts.append(sentence) }
        return Self.joinedSentences(parts)
    }
}
