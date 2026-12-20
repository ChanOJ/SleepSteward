import Testing
@testable import SleepStewardAppCore

/// Custom Sleep Now and Hibernate Now shortcuts (owner, 2026-12-20; discussion 49, I1).
@Suite struct KeyShortcutTests {
    @Test func defaultsAreControlCommandS() {
        #expect(KeyShortcut.sleepDefault == KeyShortcut(keyCode: 1, modifiers: 0x1100))
        #expect(KeyShortcut.hibernateDefault == KeyShortcut(keyCode: 1, modifiers: 0x1300))
    }

    /// macOS order: ⌃⌥⇧⌘.
    @Test func modifierSymbolsInMacOSOrder() {
        #expect(KeyShortcut(keyCode: 1, modifiers: 0x1300).modifierSymbols == "⌃⇧⌘")
        #expect(KeyShortcut(keyCode: 1, modifiers: 0x1900).modifierSymbols == "⌃⌥⌘")
        #expect(KeyShortcut(keyCode: 1, modifiers: 0x1B00).modifierSymbols == "⌃⌥⇧⌘")
    }

    @Test func specialKeysHaveNames() {
        #expect(KeyShortcut.specialKeyName(keyCode: 122) == "F1")
        #expect(KeyShortcut.specialKeyName(keyCode: 49) == "Space")
        #expect(KeyShortcut.specialKeyName(keyCode: 126) == "↑")
        // Japanese (JIS) keyboards: no layout gives these two keys a character.
        #expect(KeyShortcut.specialKeyName(keyCode: 102) == "英数")
        #expect(KeyShortcut.specialKeyName(keyCode: 104) == "かな")
        #expect(KeyShortcut.specialKeyName(keyCode: 0) == nil)  // A: a character, named by the layout
    }

    @Test func storedRoundTrip() {
        let shortcut = KeyShortcut(keyCode: 35, modifiers: 0x900)
        #expect(KeyShortcut(stored: shortcut.stored) == shortcut)
        #expect(KeyShortcut(stored: [:]) == nil)
        #expect(KeyShortcut(stored: ["keyCode": 35]) == nil)
    }

    /// No key: the default, unless the 2.0.x switch was off. An empty dictionary: removed.
    @Test func resolvedFromTheStoredKeys() {
        let fallback = KeyShortcut.sleepDefault
        let custom = KeyShortcut(keyCode: 35, modifiers: 0x900)
        #expect(KeyShortcut.resolve(stored: nil, legacyEnabled: true, fallback: fallback) == fallback)
        #expect(KeyShortcut.resolve(stored: nil, legacyEnabled: false, fallback: fallback) == nil)
        #expect(KeyShortcut.resolve(stored: [:], legacyEnabled: true, fallback: fallback) == nil)
        #expect(KeyShortcut.resolve(stored: custom.stored, legacyEnabled: false, fallback: fallback) == custom)
    }

    @Test func validation() {
        let optionCommandP = KeyShortcut(keyCode: 35, modifiers: 0x900)
        #expect(KeyShortcut.validate(KeyShortcut(keyCode: 35, modifiers: 0x200), other: nil) == .needsModifier)
        #expect(KeyShortcut.validate(KeyShortcut(keyCode: 35, modifiers: 0), other: nil) == .needsModifier)
        #expect(KeyShortcut.validate(optionCommandP, other: optionCommandP) == .sameAsOther)
        #expect(KeyShortcut.validate(optionCommandP, other: .sleepDefault) == .accepted)
        #expect(KeyShortcut.validate(KeyShortcut(keyCode: 35, modifiers: 0x800), other: nil) == .accepted)
    }
}
