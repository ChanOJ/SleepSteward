import Foundation

/// A global keyboard shortcut (Sleep Now, Hibernate Now), in Carbon terms: the virtual key code,
/// the same on every keyboard layout, and Carbon modifier flags. Custom since 2.1.0 (owner,
/// 2026-12-20; discussion 49, I1).
public struct KeyShortcut: Equatable, Sendable {
    public var keyCode: UInt32
    public var modifiers: UInt32

    public init(keyCode: UInt32, modifiers: UInt32) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    // Carbon's `cmdKey`, `shiftKey`, `optionKey` and `controlKey`.
    public static let command: UInt32 = 0x100
    public static let shift: UInt32 = 0x200
    public static let option: UInt32 = 0x800
    public static let control: UInt32 = 0x1000

    /// ⌃⌘S and ⇧⌃⌘S (`kVK_ANSI_S` is 1).
    public static let sleepDefault = KeyShortcut(keyCode: 1, modifiers: control | command)
    public static let hibernateDefault = KeyShortcut(keyCode: 1, modifiers: shift | control | command)

    /// In macOS order: ⌃⌥⇧⌘.
    public var modifierSymbols: String {
        [(Self.control, "⌃"), (Self.option, "⌥"), (Self.shift, "⇧"), (Self.command, "⌘")]
            .filter { modifiers & $0.0 != 0 }.map(\.1).joined()
    }

    /// Keys that type no character, by key code; nil for a character key, which the keyboard
    /// layout names.
    public static func specialKeyName(keyCode: UInt32) -> String? {
        switch keyCode {
        case 36: "↩"
        case 48: "⇥"
        case 49: String(localized: "Space")
        case 51: "⌫"
        case 53: "⎋"
        case 117: "⌦"
        // Japanese (JIS) keyboards, as printed on the keys.
        case 102: "英数"
        case 104: "かな"
        case 115: "↖"
        case 119: "↘"
        case 116: "⇞"
        case 121: "⇟"
        case 123: "←"
        case 124: "→"
        case 125: "↓"
        case 126: "↑"
        default: functionKeys[keyCode].map { "F\($0)" }
        }
    }

    private static let functionKeys: [UInt32: Int] = [
        122: 1, 120: 2, 99: 3, 118: 4, 96: 5, 97: 6, 98: 7, 100: 8, 101: 9, 109: 10, 103: 11, 111: 12,
        105: 13, 107: 14, 113: 15, 106: 16, 64: 17, 79: 18, 80: 19, 90: 20,
    ]

    /// As kept in the preferences; an empty dictionary means no shortcut.
    public var stored: [String: Int] { ["keyCode": Int(keyCode), "modifiers": Int(modifiers)] }

    public init?(stored: [String: Int]) {
        guard let keyCode = stored["keyCode"], let modifiers = stored["modifiers"],
              keyCode >= 0, modifiers >= 0 else { return nil }
        self.init(keyCode: UInt32(keyCode), modifiers: UInt32(modifiers))
    }

    /// The shortcut in use: none stored means the default, unless the 2.0.x "Keyboard shortcuts"
    /// switch was off.
    public static func resolve(stored: [String: Int]?, legacyEnabled: Bool, fallback: KeyShortcut) -> KeyShortcut? {
        guard let stored else { return legacyEnabled ? fallback : nil }
        return KeyShortcut(stored: stored)
    }

    public enum Validation: Equatable, Sendable {
        case accepted, needsModifier, sameAsOther
    }

    /// Shift alone would take a capital letter from every app.
    public static func validate(_ new: KeyShortcut, other: KeyShortcut?) -> Validation {
        guard new.modifiers & (command | control | option) != 0 else { return .needsModifier }
        return new == other ? .sameAsOther : .accepted
    }
}
