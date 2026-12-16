import AppKit
import SwiftUI
import DictionaryFeature
import QuickAddFeature
import QuizFeature
import SettingsFeature
import Core
import UI

/// Owns the app's windows and the navigation between them.
@MainActor
final class WindowRouter {
    private let app: AppEnvironment
    /// The main window: the dictionary and the quiz.
    private let navigation = MainNavigation()
    private lazy var quizModel = QuizModel(store: app.store, preferences: app.preferences)
    private lazy var main = StandardWindowController(
        title: "Slova", size: NSSize(width: 720, height: 800), minSize: NSSize(width: 600, height: 660),
        resizable: true, autosaveName: "SlovaDictionary", onVisibilityChange: { [weak self] showing in self?.updateActivationPolicy(showing: showing) }
    ) { [unowned self] in
        AnyView(MainView(navigation: navigation, quizModel: quizModel).environment(app, actions: actions))
    }

    private lazy var settings = StandardWindowController(
        title: L10n.Settings.title, size: NSSize(width: 520, height: 680), minSize: nil,
        resizable: false, autosaveName: nil, onVisibilityChange: { [weak self] showing in self?.updateActivationPolicy(showing: showing) }
    ) { [unowned self] in AnyView(SettingsView().environment(app, actions: actions)) }

    private lazy var quickAdd = QuickAddPanelController(
        model: QuickAddModel(store: app.store, preferences: app.preferences, translator: app.translator),
        content: { [unowned self] model, close in AnyView(QuickAddView(model: model, onClose: close).environment(app, actions: actions)) },
        onHide: { [weak self] in
            // Give focus back to the previous app unless one of Slova's windows is open.
            guard let self else { return }
            if !self.main.isVisible, !self.settings.isVisible { NSApp.hide(nil) }
        })

    init(app: AppEnvironment) {
        self.app = app
    }

    var actions: AppActions {
        AppActions(
            openDictionary: { [weak self] in self?.showDictionary() },
            openQuickAdd: { [weak self] in self?.showQuickAdd(prefill: $0) },
            openQuiz: { [weak self] in self?.showQuiz() },
            openSettings: { [weak self] in self?.showSettings() })
    }

    func showDictionary() { show(.dictionary) }
    func showQuiz() { show(.quiz) }
    func showSettings() { settings.show() }
    func showQuickAdd(prefill: String?) { quickAdd.show(prefill: prefill) }

    private func show(_ section: MainNavigation.Section) {
        navigation.section = section
        main.show()
    }

    /// Slova lives in the menu bar; while one of its windows is open it gets a Dock icon and ⌘Tab.
    private func updateActivationPolicy(showing: NSWindow? = nil) {
        let anyOpen = showing != nil || main.isVisible || settings.isVisible
        NSApp.setActivationPolicy(anyOpen ? .regular : .accessory)
    }
}

/// A titled window with SwiftUI content, created on first show and kept for reuse.
@MainActor
final class StandardWindowController: NSObject, NSWindowDelegate {
    private let title: String
    private let size: NSSize
    private let minSize: NSSize?
    private let resizable: Bool
    private let autosaveName: String?
    private let onVisibilityChange: (NSWindow?) -> Void
    private let content: () -> AnyView
    private var window: NSWindow?

    init(title: String, size: NSSize, minSize: NSSize?, resizable: Bool, autosaveName: String?,
         onVisibilityChange: @escaping (NSWindow?) -> Void, content: @escaping () -> AnyView) {
        self.title = title
        self.size = size
        self.minSize = minSize
        self.resizable = resizable
        self.autosaveName = autosaveName
        self.onVisibilityChange = onVisibilityChange
        self.content = content
    }

    var isVisible: Bool { window?.isVisible ?? false }

    func show() {
        let window = self.window ?? makeWindow()
        // Order matters: become a regular app, take focus, and only then bring the window up.
        // Ordered front while Slova was still inactive, the window stayed behind the app in use.
        onVisibilityChange(window)
        NSApp.activateForcibly()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    func windowWillClose(_ notification: Notification) {
        // The window is still visible while it closes: check on the next turn of the run loop.
        DispatchQueue.main.async { [weak self] in self?.onVisibilityChange(nil) }
    }

    private func makeWindow() -> NSWindow {
        var style: NSWindow.StyleMask = [.titled, .closable, .fullSizeContentView]
        if resizable { style.formUnion([.miniaturizable, .resizable]) }
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: style, backing: .buffered, defer: false)
        window.title = title
        window.titlebarAppearsTransparent = true
        if resizable {
            window.titleVisibility = .hidden
            window.isMovableByWindowBackground = true
        }
        if let minSize { window.minSize = minSize }
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: content())
        window.delegate = self
        window.center()
        if let autosaveName { window.setFrameAutosaveName(autosaveName) }
        self.window = window
        return window
    }
}

/// The floating quick-add panel (Spotlight-style): borderless, above other windows, hides when it loses focus.
@MainActor
final class QuickAddPanelController: NSObject, NSWindowDelegate {
    private let model: QuickAddModel
    private let content: (QuickAddModel, @escaping () -> Void) -> AnyView
    private let onHide: () -> Void
    private var panel: KeyablePanel?
    private var generation = 0

    init(model: QuickAddModel, content: @escaping (QuickAddModel, @escaping () -> Void) -> AnyView, onHide: @escaping () -> Void) {
        self.model = model
        self.content = content
        self.onHide = onHide
    }

    func show(prefill: String?) {
        let panel = self.panel ?? makePanel()
        generation += 1
        model.prepare(term: prefill ?? "")
        position(panel)

        NSApp.activateForcibly()
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.16
            panel.animator().alphaValue = 1
        }
        model.activate()
    }

    func hide() {
        guard let panel, panel.isVisible else { return }
        let gen = generation
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.14
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, gen == self.generation else { return }
                panel.orderOut(nil)
                panel.alphaValue = 1
                self.onHide()
            }
        })
    }

    func windowDidResignKey(_ notification: Notification) {
        // Stay open while a sheet or a language menu has focus.
        if panel?.attachedSheet == nil, !model.isChoosingLanguage { hide() }
    }

    private func makePanel() -> KeyablePanel {
        let size = QuickAddView.size
        let panel = KeyablePanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false // SwiftUI draws the shadow — softer and deeper
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.onCancel = { [weak self] in self?.hide() }

        let host = NSHostingView(rootView: content(model) { [weak self] in self?.hide() })
        host.sizingOptions = []
        host.frame = NSRect(origin: .zero, size: size)
        panel.contentView = host
        self.panel = panel
        return panel
    }

    /// Centered horizontally on the screen with the mouse, a little above the middle.
    private func position(_ panel: NSPanel) {
        let size = QuickAddView.size
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { panel.center(); return }
        let origin = NSPoint(x: frame.midX - size.width / 2, y: frame.minY + frame.height * 0.70 - size.height + 40)
        panel.setFrame(NSRect(origin: origin, size: size), display: false)
    }
}

/// A borderless panel that can take keyboard focus and closes on Esc.
final class KeyablePanel: NSPanel {
    var onCancel: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func cancelOperation(_ sender: Any?) { onCancel?() }
}

/// `activate(ignoringOtherApps:)` is deprecated since macOS 14, but the cooperative `activate()` that replaced it
/// is often refused to a menu-bar app, which leaves its windows behind the app in use. Called through a protocol
/// so the one place that needs it doesn't add a deprecation warning.
@objc private protocol ForcedActivation {
    func activateIgnoringOtherApps(_ flag: Bool)
}

extension NSApplication {
    func activateForcibly() {
        unsafeBitCast(self, to: ForcedActivation.self).activateIgnoringOtherApps(true)
    }
}
