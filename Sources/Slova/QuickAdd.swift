import AppKit
import SwiftUI
import Translation

// MARK: - Panel

final class KeyablePanel: NSPanel {
    var onCancel: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func cancelOperation(_ sender: Any?) { onCancel?() }
}

/// Floating quick-add window (Spotlight-style).
@MainActor
final class QuickAddController: NSObject, NSWindowDelegate {
    static let shared = QuickAddController()

    let model = QuickAddModel()
    private var panel: KeyablePanel?
    private var generation = 0

    private static let size = NSSize(width: 560, height: 520)

    func show(prefill: String?) {
        let panel = self.panel ?? makePanel()
        generation += 1
        model.prepare(term: prefill ?? "")
        position(panel)

        NSApp.activate()
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.16
            panel.animator().alphaValue = 1
        }
        model.focusToken &+= 1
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
                // Give focus back to the previous app unless the dictionary is open.
                if !DictionaryWindowController.shared.isVisible { NSApp.hide(nil) }
            }
        })
    }

    func windowDidResignKey(_ notification: Notification) {
        if panel?.attachedSheet == nil { hide() }
    }

    private func makePanel() -> KeyablePanel {
        let panel = KeyablePanel(
            contentRect: NSRect(origin: .zero, size: Self.size),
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

        let root = QuickAddView(
            model: model,
            onClose: { [weak self] in self?.hide() },
            onOpenDictionary: { [weak self] in
                self?.hide()
                DictionaryWindowController.shared.show()
            }
        )
        let host = NSHostingView(rootView: root)
        host.sizingOptions = []
        host.frame = NSRect(origin: .zero, size: Self.size)
        panel.contentView = host
        self.panel = panel
        return panel
    }

    private func position(_ panel: NSPanel) {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { panel.center(); return }
        let origin = NSPoint(
            x: frame.midX - Self.size.width / 2,
            y: frame.minY + frame.height * 0.70 - Self.size.height + 40
        )
        panel.setFrame(NSRect(origin: origin, size: Self.size), display: false)
    }
}

// MARK: - Model

@MainActor
final class QuickAddModel: ObservableObject {
    enum Outcome: Equatable { case none, added, updated }

    @Published var term = ""
    @Published var translation = ""
    @Published var note = ""
    @Published var translationEdited = false
    @Published var translationIsAuto = false
    @Published var isTranslating = false
    @Published var outcome: Outcome = .none
    @Published var focusToken = 0

    /// Languages of this word and its translation.
    @Published var pair = LanguagePair(source: "en", target: "uk")
    /// The word language was guessed (shows an "auto" tag).
    @Published var sourceDetected = false
    /// The user chose the languages for this word by hand: stop detecting.
    @Published var pairLocked = false
    /// Whether Apple Translation can translate `pair` on this Mac.
    @Published var pairStatus: LanguageAvailability.Status?
    /// A language menu is open (the panel must not hide when it takes focus).
    var isChoosingLanguage = false

    func prepare(term: String) {
        self.term = term
        translation = ""
        note = ""
        translationEdited = false
        translationIsAuto = false
        isTranslating = false
        outcome = .none
        pairLocked = false
        pairStatus = nil
        detectPair()
    }

    /// Picks the languages for the current word from Settings (fixed or detected).
    func detectPair() {
        guard !pairLocked else { return }
        let settings = AppSettings.shared
        var priors = WordStore.shared.sourceLanguageWeights
        priors[settings.lastSourceLanguage, default: 0] += 0.3
        let text = term.trimmingCharacters(in: .whitespacesAndNewlines)
        let result = settings.pair(for: text.isEmpty ? " " : text,
                                   candidates: TranslatorState.shared.supportedLanguages, priors: priors)
        if result.pair != pair { pair = result.pair }
        sourceDetected = result.detected && !text.isEmpty
    }

    func setSource(_ code: String) {
        pairLocked = true
        sourceDetected = false
        pair = LanguagePair(source: code, target: code == pair.target ? AppSettings.shared.target(avoiding: code) : pair.target)
    }

    func setTarget(_ code: String) {
        pairLocked = true
        if code == pair.source {
            // Picking the word's own language as the target swaps the pair.
            sourceDetected = false
            pair = LanguagePair(source: pair.target, target: code)
        } else {
            pair.target = code
        }
    }

    func swap() {
        pairLocked = true
        sourceDetected = false
        pair = LanguagePair(source: pair.target, target: pair.source)
        if translationIsAuto || !translationEdited {
            translation = ""
            translationIsAuto = false
        }
    }

    func detectAgain() {
        pairLocked = false
        detectPair()
    }
}

// MARK: - View

struct QuickAddView: View {
    @ObservedObject var model: QuickAddModel
    @ObservedObject private var store = WordStore.shared
    @ObservedObject private var translator = TranslatorState.shared
    @Environment(\.colorScheme) private var scheme
    let onClose: () -> Void
    let onOpenDictionary: () -> Void

    private enum Field { case term, translation, note }
    @FocusState private var focus: Field?
    @State private var config: TranslationSession.Configuration?
    @State private var debounce: Task<Void, Never>?

    private var trimmedTerm: String { model.term.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var existing: Word? { store.word(matching: trimmedTerm, language: model.pair.source) }

    var body: some View {
        VStack(spacing: 0) {
            card
            Spacer(minLength: 0)
        }
        .frame(width: 560, height: 520, alignment: .top)
        .translationTask(config) { session in
            await translate(with: session)
        }
        .onChange(of: model.term) { _, _ in scheduleTranslation() }
        .onChange(of: model.pair) { _, _ in scheduleTranslation(immediate: true, redetect: false) }
        .onChange(of: model.focusToken) { _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { focus = .term }
            Task { await translator.loadSupportedLanguages() }
            scheduleTranslation(immediate: true)
        }
        .onExitCommand(perform: onClose)
    }

    // MARK: Card

    private var card: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            fields
            statusLine
            footer
        }
        .padding(20)
        .frame(width: 480)
        .background(cardBackground)
        .overlay { if model.outcome != .none { successOverlay } }
        .padding(.top, 36)
    }

    private var header: some View {
        HStack(spacing: 12) {
            IconTile(symbol: "character.book.closed.fill", size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.QuickAdd.title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                Text(L10n.QuickAdd.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            KeyHint(key: "⏎", label: L10n.QuickAdd.hintSave)
            KeyHint(key: "esc", label: L10n.QuickAdd.hintClose)
        }
    }

    private var fields: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                TextField(L10n.QuickAdd.wordPlaceholder, text: $model.term)
                    .textFieldStyle(.plain)
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .focused($focus, equals: .term)
                    .onSubmit(save)
                if !trimmedTerm.isEmpty {
                    Button { Speaker.say(trimmedTerm, language: model.pair.source) } label: { Image(systemName: "speaker.wave.2.fill") }
                        .buttonStyle(IconButtonStyle())
                        .help(L10n.Common.pronounce)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)

            languageBar
                .padding(.horizontal, 12)
                .padding(.bottom, 12)

            Divider().opacity(0.6)

            HStack(spacing: 10) {
                LanguageBadge(code: model.pair.target, size: 9)
                    .frame(width: 26)
                TextField(L10n.QuickAdd.translationPlaceholder, text: translationBinding)
                    .textFieldStyle(.plain)
                    .font(.system(size: 17))
                    .focused($focus, equals: .translation)
                    .onSubmit(save)
                if model.isTranslating {
                    ProgressView().controlSize(.small)
                } else if model.translationIsAuto {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Palette.accent)
                        .help(L10n.QuickAdd.autoTranslated)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().opacity(0.6)

            HStack(spacing: 10) {
                Image(systemName: "text.quote")
                    .foregroundStyle(.secondary)
                    .frame(width: 26)
                TextField(L10n.QuickAdd.notePlaceholder, text: $model.note)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .focused($focus, equals: .note)
                    .onSubmit(save)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
        }
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.primary.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
        .animation(.easeOut(duration: 0.15), value: trimmedTerm.isEmpty)
    }

    /// "ES Іспанська [auto] ⇄ UK Українська"
    private var languageBar: some View {
        HStack(spacing: 6) {
            LanguageMenu(
                selection: Binding(get: { model.pair.source }, set: { model.setSource($0) }),
                languages: translator.supportedLanguages,
                detected: model.sourceDetected,
                onDetect: { model.detectAgain() })
            Button { model.swap() } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(Color.primary.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help(L10n.QuickAdd.swap)
            LanguageMenu(
                selection: Binding(get: { model.pair.target }, set: { model.setTarget($0) }),
                languages: translator.supportedLanguages)
            Spacer(minLength: 0)
        }
        .background(MenuTrackingObserver { model.isChoosingLanguage = $0 })
    }

    @ViewBuilder
    private var statusLine: some View {
        if let existing {
            Label {
                if existing.translation.isEmpty {
                    Text(L10n.QuickAdd.existsNoTranslation)
                } else if existing.learned {
                    Text(L10n.QuickAdd.existsLearned(existing.translation))
                } else {
                    Text(L10n.QuickAdd.exists(existing.translation))
                }
            } icon: {
                Image(systemName: "exclamationmark.circle.fill")
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Palette.amber)
        } else if model.pairStatus == .supported {
            Button {
                translator.pendingDownload = model.pair
                onOpenDictionary()
            } label: {
                Label(L10n.QuickAdd.packMissing(Languages.name(model.pair.source), Languages.name(model.pair.target)),
                      systemImage: "arrow.down.circle")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.link)
        } else if model.pairStatus == .unsupported {
            Label(L10n.QuickAdd.packUnsupported, systemImage: "info.circle")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
    }

    private var footer: some View {
        HStack {
            HStack(spacing: 6) {
                Circle().fill(Palette.mint).frame(width: 7, height: 7)
                Text(L10n.QuickAdd.footer(words: store.words.count, learned: store.learnedCount))
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            Spacer()
            Button(action: save) {
                Label(existing == nil ? L10n.QuickAdd.add : L10n.QuickAdd.update,
                      systemImage: existing == nil ? "plus" : "arrow.triangle.2.circlepath")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(trimmedTerm.isEmpty)
        }
    }

    private var cardBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return ZStack {
            shape
                .fill(Color(nsColor: .windowBackgroundColor))
                .shadow(color: Palette.indigo.opacity(0.28), radius: 34, x: 0, y: 18)
                .shadow(color: .black.opacity(0.22), radius: 10, x: 0, y: 5)
            if DocsRenderer.isRendering {
                shape.fill(Color(nsColor: .textBackgroundColor).opacity(0.96)) // a behind-window blur can't be captured off-screen
            } else {
                VisualEffect(material: .popover, blending: .behindWindow, cornerRadius: 24)
            }
            shape.fill(LinearGradient(
                colors: [Palette.indigo.opacity(0.12), Palette.violet.opacity(0.05), .clear],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            shape.strokeBorder(
                LinearGradient(colors: [.white.opacity(scheme == .dark ? 0.2 : 0.55), .white.opacity(0.06)], startPoint: .top, endPoint: .bottom),
                lineWidth: 1)
        }
    }

    private var successOverlay: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.ultraThinMaterial)
            VStack(spacing: 12) {
                Circle()
                    .fill(Palette.learned)
                    .frame(width: 64, height: 64)
                    .overlay(Image(systemName: "checkmark").font(.system(size: 28, weight: .bold)).foregroundStyle(.white))
                    .shadow(color: Palette.mint.opacity(0.5), radius: 14, y: 6)
                Text(model.outcome == .added ? L10n.QuickAdd.added : L10n.QuickAdd.updated)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                Text(trimmedTerm).foregroundStyle(.secondary)
            }
        }
        .transition(.scale(scale: 0.92).combined(with: .opacity))
    }

    // MARK: Logic

    private var translationBinding: Binding<String> {
        Binding(
            get: { model.translation },
            set: { newValue in
                model.translation = newValue
                model.translationEdited = !newValue.isEmpty
                model.translationIsAuto = false
            }
        )
    }

    private func scheduleTranslation(immediate: Bool = false, redetect: Bool = true) {
        debounce?.cancel()
        guard !trimmedTerm.isEmpty else {
            if !model.translationEdited { model.translation = "" }
            model.translationIsAuto = false
            model.sourceDetected = false
            model.pairStatus = nil
            return
        }
        debounce = Task { @MainActor in
            if !immediate { try? await Task.sleep(for: .milliseconds(300)) }
            guard !Task.isCancelled else { return }
            if redetect { model.detectPair() } // may change the pair → this runs again for the new pair
            guard !model.translationEdited else { return }

            // The word already exists — show its saved translation.
            if let existing, !existing.translation.isEmpty, existing.targetLanguage == model.pair.target {
                model.translation = existing.translation
                model.translationIsAuto = false
                return
            }
            let pair = model.pair
            let status = await translator.status(for: pair)
            guard !Task.isCancelled, pair == model.pair else { return }
            model.pairStatus = status
            guard status == .installed else {
                if model.translationIsAuto { model.translation = ""; model.translationIsAuto = false }
                return
            }
            let next = pair.configuration
            if config?.source == next.source, config?.target == next.target {
                config?.invalidate()
            } else {
                config = next
            }
        }
    }

    private func translate(with session: TranslationSession) async {
        let text = trimmedTerm
        let pair = model.pair
        guard !text.isEmpty, !model.translationEdited else { return }
        model.isTranslating = true
        defer { model.isTranslating = false }
        do {
            let response = try await session.translate(text)
            if text == trimmedTerm, pair == model.pair, !model.translationEdited {
                model.translation = response.targetText
                model.translationIsAuto = true
            }
        } catch {
            NSLog("Slova: translation failed: \(error)")
        }
    }

    private func save() {
        guard !trimmedTerm.isEmpty, model.outcome == .none else { return }
        let result = store.add(term: trimmedTerm, translation: model.translation, note: model.note, pair: model.pair)
        AppSettings.shared.lastSourceLanguage = model.pair.source
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            model.outcome = result == .added ? .added : .updated
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { onClose() }
    }
}

/// Reports when a menu (e.g. a language picker) opens or closes, so the floating panel doesn't hide meanwhile.
private struct MenuTrackingObserver: NSViewRepresentable {
    var onChange: (Bool) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        context.coordinator.observe(onChange)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        private var tokens: [NSObjectProtocol] = []

        func observe(_ onChange: @escaping (Bool) -> Void) {
            let center = NotificationCenter.default
            tokens.append(center.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { _ in onChange(true) })
            tokens.append(center.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: .main) { _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { onChange(false) }
            })
        }

        deinit { tokens.forEach(NotificationCenter.default.removeObserver) }
    }
}
