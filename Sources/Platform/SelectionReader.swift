import AppKit
import ApplicationServices

/// Reads the text selected in the frontmost application:
/// 1) via the Accessibility API (the clipboard is left untouched);
/// 2) if that fails, by simulating ⌘C and then restoring the clipboard.
/// Both approaches require the Accessibility permission.
@MainActor
public enum SelectionReader {
    public static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Shows the system permission prompt (macOS only shows it once).
    @discardableResult
    public static func requestPermission() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    public static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    public static func selectedText() async -> String? {
        guard isTrusted else { return nil }
        // Never read from Slova itself.
        if NSWorkspace.shared.frontmostApplication?.processIdentifier == ProcessInfo.processInfo.processIdentifier {
            return nil
        }
        if let text = viaAccessibility(), !text.isEmpty { return text }
        return await viaCopyCommand()
    }

    // MARK: Accessibility

    private static func viaAccessibility() -> String? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.25)
        var focused: AnyObject?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
              let element = focused, CFGetTypeID(element) == AXUIElementGetTypeID()
        else { return nil }
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element as! AXUIElement, kAXSelectedTextAttribute as CFString, &value) == .success
        else { return nil }
        return (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: ⌘C fallback

    private static func viaCopyCommand() async -> String? {
        let pb = NSPasteboard.general
        let saved = snapshot(pb)
        let before = pb.changeCount

        postCommandC()

        // Wait for the app to copy (up to ~400 ms).
        var copied: String?
        for _ in 0..<20 {
            try? await Task.sleep(for: .milliseconds(20))
            if pb.changeCount != before {
                copied = pb.string(forType: .string)
                break
            }
        }

        if pb.changeCount != before { restore(saved, to: pb) }
        return copied?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func postCommandC() {
        let source = CGEventSource(stateID: .hidSystemState)
        let keyC: CGKeyCode = 0x08
        let down = CGEvent(keyboardEventSource: source, virtualKey: keyC, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: keyC, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }

    private static func snapshot(_ pb: NSPasteboard) -> [[NSPasteboard.PasteboardType: Data]] {
        (pb.pasteboardItems ?? []).map { item in
            var dict: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                if let data = item.data(forType: type) { dict[type] = data }
            }
            return dict
        }
    }

    private static func restore(_ items: [[NSPasteboard.PasteboardType: Data]], to pb: NSPasteboard) {
        pb.clearContents()
        guard !items.isEmpty else { return }
        let restored = items.map { dict -> NSPasteboardItem in
            let item = NSPasteboardItem()
            for (type, data) in dict { item.setData(data, forType: type) }
            return item
        }
        pb.writeObjects(restored)
    }
}
