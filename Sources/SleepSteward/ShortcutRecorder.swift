import AppKit
import SwiftUI
import SleepStewardAppCore

/// A field that shows a global shortcut and records a new one when clicked (App tab): the keys
/// pressed become the shortcut, Escape cancels, Delete removes it. The global shortcuts are off
/// while it records, so that typing ⌃⌘S does not put the Mac to sleep. AppKit, because SwiftUI
/// cannot read raw key presses here (and `@State` is unavailable with the Command Line Tools).
struct ShortcutRecorderField: NSViewRepresentable {
    let shortcut: KeyShortcut?
    let accessibilityTitle: String
    /// Returns why the shortcut was refused, or nil once saved; nil removes it.
    let onChange: (KeyShortcut?) -> String?

    func makeNSView(context: Context) -> ShortcutRecorderButton {
        let button = ShortcutRecorderButton()
        button.onChange = onChange
        button.setAccessibilityLabel(accessibilityTitle)
        button.shortcut = shortcut
        return button
    }

    func updateNSView(_ button: ShortcutRecorderButton, context: Context) {
        button.onChange = onChange
        button.shortcut = shortcut
    }
}

final class ShortcutRecorderButton: NSButton {
    var onChange: (KeyShortcut?) -> String? = { _ in nil }
    var shortcut: KeyShortcut? {
        didSet { if !recording, message == nil { showShortcut() } }
    }
    private var recording = false
    private var clickMonitor: Any?
    private var message: String?

    init() {
        super.init(frame: .zero)
        bezelStyle = .rounded
        setButtonType(.momentaryPushIn)
        target = self
        action = #selector(startRecording)
        showShortcut()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override var intrinsicContentSize: NSSize {
        NSSize(width: max(110, super.intrinsicContentSize.width), height: super.intrinsicContentSize.height)
    }

    override var acceptsFirstResponder: Bool { true }

    /// VoiceOver reads the row's title as the label (SwiftUI), and this as the value.
    override func accessibilityValue() -> Any? { title }

    @objc private func startRecording() {
        guard !recording else { return }
        recording = true
        message = nil
        GlobalHotKeys.shared.suspend()
        title = String(localized: "Type the shortcut")
        window?.makeFirstResponder(self)
        // A click on a SwiftUI control does not take the first responder: stop on any click
        // outside this field.
        clickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, self.recording else { return }
                let inside = event.window === self.window
                    && self.bounds.contains(self.convert(event.locationInWindow, from: nil))
                if !inside {
                    self.window?.makeFirstResponder(nil)
                    self.stopRecording()
                }
            }
            return event
        }
    }

    private func stopRecording() {
        guard recording else { return }
        recording = false
        clickMonitor.map(NSEvent.removeMonitor)
        clickMonitor = nil
        GlobalHotKeys.shared.resume()
        if message == nil { showShortcut() }
    }

    private func showShortcut() {
        title = shortcut.map(Shortcuts.title) ?? String(localized: "None")
    }

    override func resignFirstResponder() -> Bool {
        stopRecording()
        return super.resignFirstResponder()
    }

    private var resignObserver: NSObjectProtocol?

    /// Another window or app in front cancels: the global shortcuts must not stay off.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        resignObserver.map(NotificationCenter.default.removeObserver)
        resignObserver = nil
        guard let window else { return stopRecording() }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: window, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.recording else { return }
                self.window?.makeFirstResponder(nil)
                self.stopRecording()
            }
        }
    }

    // ⌘ and ⌃ combinations come here before `keyDown`.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard recording, window?.firstResponder === self else { return super.performKeyEquivalent(with: event) }
        record(event)
        return true
    }

    override func keyDown(with event: NSEvent) {
        guard recording else { return super.keyDown(with: event) }
        record(event)
    }

    /// The modifiers held so far, while no key is pressed yet.
    override func flagsChanged(with event: NSEvent) {
        guard recording else { return super.flagsChanged(with: event) }
        let held = KeyShortcut(keyCode: 0, modifiers: Self.carbonModifiers(event.modifierFlags)).modifierSymbols
        title = held.isEmpty ? String(localized: "Type the shortcut") : held
    }

    private func record(_ event: NSEvent) {
        let modifiers = Self.carbonModifiers(event.modifierFlags)
        let keyCode = UInt32(event.keyCode)
        if modifiers == 0, keyCode == 53 {  // Escape
            window?.makeFirstResponder(nil)
            return
        }
        let new: KeyShortcut? = modifiers == 0 && (keyCode == 51 || keyCode == 117)  // Delete, Forward Delete
            ? nil : KeyShortcut(keyCode: keyCode, modifiers: modifiers)
        if let refusal = onChange(new) {
            show(refusal)
        } else {
            shortcut = new
        }
        window?.makeFirstResponder(nil)
    }

    /// For 2 s, then the shortcut again (the old one when refused).
    private func show(_ refusal: String) {
        message = refusal
        title = refusal
        NSAccessibility.post(element: self, notification: .announcementRequested,
                             userInfo: [.announcement: refusal, .priority: NSAccessibilityPriorityLevel.high.rawValue])
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.message == refusal else { return }
            self.message = nil
            if !self.recording { self.showShortcut() }
        }
    }

    private static func carbonModifiers(_ flags: NSEvent.ModifierFlags) -> UInt32 {
        var result: UInt32 = 0
        if flags.contains(.control) { result |= KeyShortcut.control }
        if flags.contains(.option) { result |= KeyShortcut.option }
        if flags.contains(.shift) { result |= KeyShortcut.shift }
        if flags.contains(.command) { result |= KeyShortcut.command }
        return result
    }
}
