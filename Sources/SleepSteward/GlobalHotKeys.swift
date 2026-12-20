import AppKit
import Carbon.HIToolbox
import SleepStewardAppCore

/// Sleep Now and Hibernate Now (full edition) from any app, with the shortcuts chosen in the App
/// tab (⌃⌘S and ⇧⌃⌘S by default, `KeyShortcut`). Carbon hot keys need no Accessibility permission
/// and work in the sandbox. Key codes, not characters, so a key is the same on every keyboard
/// layout. No Hibernate Now shortcut with hybrid sleep on.
@MainActor
final class GlobalHotKeys {
    static let shared = GlobalHotKeys()

    var onSleep: () -> Void = {}
    var onHibernate: () -> Void = {}

    private var hotKeys: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    private static let signature: OSType = 0x434C_5354  // "CLST"
    private var wanted: (sleep: KeyShortcut?, hibernate: KeyShortcut?) = (nil, nil)
    /// Nested: a field records, and a check runs meanwhile.
    private var suspensions = 0

    func update(sleep: KeyShortcut?, hibernate: KeyShortcut?) {
        wanted = (sleep, hibernate)
        apply()
    }

    /// While a shortcut field records: pressing the current shortcut must not put the Mac to sleep.
    func suspend() {
        suspensions += 1
        apply()
    }

    func resume() {
        suspensions = max(0, suspensions - 1)
        apply()
    }

    /// Whether macOS accepts this shortcut now (another app may hold it). Suspended meanwhile, so
    /// that Sleep Steward's own shortcuts do not count.
    func canRegister(_ shortcut: KeyShortcut) -> Bool {
        guard let ref = register(shortcut, id: 99) else { return false }
        UnregisterEventHotKey(ref)
        return true
    }

    private func apply() {
        hotKeys.forEach { UnregisterEventHotKey($0) }
        hotKeys = []
        guard suspensions == 0 else { return }
        installHandler()
        if let sleep = wanted.sleep, let ref = register(sleep, id: 1) { hotKeys.append(ref) }
        if Edition.current.hasBackgroundService, let hibernate = wanted.hibernate,
           let ref = register(hibernate, id: 2) { hotKeys.append(ref) }
    }

    private func register(_ shortcut: KeyShortcut, id: UInt32) -> EventHotKeyRef? {
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(shortcut.keyCode, shortcut.modifiers,
                                         EventHotKeyID(signature: Self.signature, id: id),
                                         GetApplicationEventTarget(), 0, &ref)
        return status == noErr ? ref : nil
    }

    private func installHandler() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKey = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKey)
            let id = hotKey.id
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if id == 1 { GlobalHotKeys.shared.onSleep() } else if id == 2 { GlobalHotKeys.shared.onHibernate() }
                }
            }
            return noErr
        }, 1, &spec, nil, &handler)
    }
}

/// The two shortcuts as the preferences hold them.
enum Shortcuts {
    enum Action { case sleep, hibernate }

    static func current(_ action: Action) -> KeyShortcut? {
        let defaults = UserDefaults.standard
        return KeyShortcut.resolve(stored: defaults.dictionary(forKey: key(action)) as? [String: Int],
                                   legacyEnabled: defaults.bool(forKey: DefaultsKey.keyboardShortcuts),
                                   fallback: fallback(action))
    }

    static func set(_ action: Action, _ shortcut: KeyShortcut?) {
        UserDefaults.standard.set(shortcut?.stored ?? [:], forKey: key(action))
    }

    static func fallback(_ action: Action) -> KeyShortcut {
        action == .sleep ? .sleepDefault : .hibernateDefault
    }

    private static func key(_ action: Action) -> String {
        action == .sleep ? DefaultsKey.sleepNowShortcut : DefaultsKey.hibernateNowShortcut
    }

    /// "⌃⌘S", "⌥⌘F1": the key as the current keyboard layout types it.
    static func title(_ shortcut: KeyShortcut) -> String {
        shortcut.modifierSymbols + (KeyShortcut.specialKeyName(keyCode: shortcut.keyCode)
            ?? character(keyCode: shortcut.keyCode)?.uppercased() ?? "#\(shortcut.keyCode)")
    }

    /// The character a key types with no modifier in the current layout (AZERTY's A key: "a").
    static func character(keyCode: UInt32) -> String? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        return data.withUnsafeBytes { bytes -> String? in
            guard let layout = bytes.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else { return nil }
            var deadKeys: UInt32 = 0
            var length = 0
            var chars = [UniChar](repeating: 0, count: 4)
            let status = UCKeyTranslate(layout, UInt16(keyCode), UInt16(kUCKeyActionDisplay), 0,
                                        UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit),
                                        &deadKeys, chars.count, &length, &chars)
            guard status == noErr, length > 0 else { return nil }
            let text = String(utf16CodeUnits: chars, count: length)
            return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
        }
    }
}
