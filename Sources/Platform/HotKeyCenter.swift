import AppKit
import Carbon.HIToolbox

/// A global keyboard shortcut, e.g. ⌃⌥W.
public struct HotKey: Sendable {
    public var keyCode: Int
    public var modifiers: Int

    public init(keyCode: Int, modifiers: Int) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    public static func controlOption(_ keyCode: Int) -> HotKey {
        HotKey(keyCode: keyCode, modifiers: controlKey | optionKey)
    }
}

/// Global hotkeys via Carbon — they don't require the Accessibility permission.
/// One instance per process: Carbon delivers every hotkey to a single application handler.
@MainActor
public final class HotKeyCenter {
    public static let shared = HotKeyCenter()

    private var actions: [UInt32: @MainActor () -> Void] = [:]
    private var refs: [EventHotKeyRef] = []
    private var nextID: UInt32 = 1
    private var handlerInstalled = false
    private let signature: OSType = 0x534C_5641 // 'SLVA'

    private init() {}

    @discardableResult
    public func register(_ hotKey: HotKey, action: @escaping @MainActor () -> Void) -> Bool {
        installHandlerIfNeeded()
        let id = nextID
        nextID += 1
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(hotKey.keyCode), UInt32(hotKey.modifiers),
            EventHotKeyID(signature: signature, id: id),
            GetApplicationEventTarget(), 0, &ref
        )
        guard status == noErr, let ref else {
            NSLog("Slova: failed to register hotkey (status \(status))")
            return false
        }
        refs.append(ref)
        actions[id] = action
        return true
    }

    public func unregisterAll() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs.removeAll()
        actions.removeAll()
    }

    private func fire(_ id: UInt32) { actions[id]?() }

    private func installHandlerIfNeeded() {
        guard !handlerInstalled else { return }
        handlerInstalled = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKeyID = EventHotKeyID()
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID
            )
            let id = hotKeyID.id
            DispatchQueue.main.async { MainActor.assumeIsolated { HotKeyCenter.shared.fire(id) } }
            return noErr
        }, 1, &spec, nil, nil)
    }
}
