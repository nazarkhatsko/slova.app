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

    private static let size = NSSize(width: 560, height: 470)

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

    func prepare(term: String) {
        self.term = term
        translation = ""
        note = ""
        translationEdited = false
        translationIsAuto = false
        isTranslating = false
        outcome = .none
    }
}

// MARK: - View

struct QuickAddView: View {
    @ObservedObject var model: QuickAddModel
    @ObservedObject private var store = WordStore.shared
    @ObservedObject private var translator = TranslatorState.shared
    let onClose: () -> Void
    let onOpenDictionary: () -> Void

    private enum Field { case term, translation, note }
    @FocusState private var focus: Field?
    @State private var config: TranslationSession.Configuration?
    @State private var debounce: Task<Void, Never>?

    private var trimmedTerm: String { model.term.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var existing: Word? { store.word(matching: trimmedTerm) }

    var body: some View {
        VStack(spacing: 0) {
            card
            Spacer(minLength: 0)
        }
        .frame(width: 560, height: 470, alignment: .top)
        .translationTask(config) { session in
            await translate(with: session)
        }
        .onChange(of: model.term) { _, _ in scheduleTranslation() }
        .onChange(of: model.focusToken) { _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { focus = .term }
            Task { await translator.refresh() }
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
                Text("Add a Word")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                Text("to your dictionary")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            KeyHint(key: "⏎", label: "save")
            KeyHint(key: "esc", label: "close")
        }
    }

    private var fields: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                TextField("English word", text: $model.term)
                    .textFieldStyle(.plain)
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .focused($focus, equals: .term)
                    .onSubmit(save)
                if !trimmedTerm.isEmpty {
                    Button { Speaker.say(trimmedTerm) } label: { Image(systemName: "speaker.wave.2.fill") }
                        .buttonStyle(IconButtonStyle())
                        .help("Pronounce")
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            Divider().opacity(0.6)

            HStack(spacing: 10) {
                Image(systemName: "globe.europe.africa.fill")
                    .foregroundStyle(Palette.accent)
                    .frame(width: 18)
                TextField("Ukrainian translation", text: translationBinding)
                    .textFieldStyle(.plain)
                    .font(.system(size: 17))
                    .focused($focus, equals: .translation)
                    .onSubmit(save)
                if model.isTranslating {
                    ProgressView().controlSize(.small)
                } else if model.translationIsAuto {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Palette.accent)
                        .help("Translated automatically (offline, Apple Translation)")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().opacity(0.6)

            HStack(spacing: 10) {
                Image(systemName: "text.quote")
                    .foregroundStyle(.secondary)
                    .frame(width: 18)
                TextField("Example or note — optional", text: $model.note)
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

    @ViewBuilder
    private var statusLine: some View {
        if let existing {
            Label {
                if existing.translation.isEmpty {
                    Text("Already in your dictionary. Saving will add the translation.")
                } else if existing.learned {
                    Text("Already in your dictionary: “\(existing.translation)” · learned")
                } else {
                    Text("Already in your dictionary: “\(existing.translation)”")
                }
            } icon: {
                Image(systemName: "exclamationmark.circle.fill")
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Palette.amber)
        } else if translator.needsDownload {
            Button(action: onOpenDictionary) {
                Label("Auto-translation is off — download the language pack", systemImage: "arrow.down.circle")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.link)
        }
    }

    private var footer: some View {
        HStack {
            HStack(spacing: 6) {
                Circle().fill(Palette.mint).frame(width: 7, height: 7)
                Text("Words: \(store.words.count) · learned: \(store.learnedCount)")
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            Spacer()
            Button(action: save) {
                Label(existing == nil ? LocalizedStringKey("Add") : LocalizedStringKey("Update"), systemImage: existing == nil ? "plus" : "arrow.triangle.2.circlepath")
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
                shape.fill(Color.white.opacity(0.96)) // a behind-window blur can't be captured off-screen
            } else {
                VisualEffect(material: .popover, blending: .behindWindow, cornerRadius: 24)
            }
            shape.fill(LinearGradient(
                colors: [Palette.indigo.opacity(0.12), Palette.violet.opacity(0.05), .clear],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            shape.strokeBorder(
                LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom),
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
                Text(model.outcome == .added ? LocalizedStringKey("Added to your dictionary") : LocalizedStringKey("Word updated"))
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

    private func scheduleTranslation(immediate: Bool = false) {
        debounce?.cancel()
        guard !model.translationEdited else { return }
        guard !trimmedTerm.isEmpty else {
            model.translation = ""
            model.translationIsAuto = false
            return
        }
        // The word already exists — show its saved translation.
        if let existing, !existing.translation.isEmpty {
            model.translation = existing.translation
            model.translationIsAuto = false
            return
        }
        debounce = Task { @MainActor in
            if !immediate { try? await Task.sleep(for: .milliseconds(350)) }
            if translator.status == nil { await translator.refresh() }
            guard !Task.isCancelled, translator.isReady else { return }
            if config == nil {
                config = TranslationSession.Configuration(source: TranslatorState.source, target: TranslatorState.target)
            } else {
                config?.invalidate()
            }
        }
    }

    private func translate(with session: TranslationSession) async {
        let text = trimmedTerm
        guard !text.isEmpty, !model.translationEdited else { return }
        model.isTranslating = true
        defer { model.isTranslating = false }
        do {
            let response = try await session.translate(text)
            if text == trimmedTerm && !model.translationEdited {
                model.translation = response.targetText
                model.translationIsAuto = true
            }
        } catch {
            NSLog("Slovo: translation failed: \(error)")
        }
    }

    private func save() {
        guard !trimmedTerm.isEmpty, model.outcome == .none else { return }
        let result = store.add(term: trimmedTerm, translation: model.translation, note: model.note)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            model.outcome = result == .added ? .added : .updated
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { onClose() }
    }
}
