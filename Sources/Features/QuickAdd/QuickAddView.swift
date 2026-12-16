import AppKit
import SwiftUI
import Core
import Platform
import UI
import Translation

/// The floating quick-add card (Spotlight-style).
public struct QuickAddView: View {
    /// The panel's size: the card plus room for its shadow.
    public static let size = CGSize(width: 560, height: 520)

    @Bindable var model: QuickAddModel
    let onClose: () -> Void

    @Environment(\.appActions) private var actions
    @Environment(\.speak) private var speak
    @Environment(\.isSnapshot) private var isSnapshot

    private enum Field { case term, translation, note }
    @FocusState private var focus: Field?

    public init(model: QuickAddModel, onClose: @escaping () -> Void) {
        self.model = model
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            card
            Spacer(minLength: 0)
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .top)
        .translationTask(model.configuration) { session in
            await model.translate(with: session)
        }
        .onChange(of: model.term) { _, _ in model.scheduleTranslation() }
        .onChange(of: model.pair) { _, _ in model.scheduleTranslation(immediate: true, redetect: false) }
        .onChange(of: model.focusToken) { _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { focus = .term }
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
                if !model.trimmedTerm.isEmpty {
                    Button { speak(model.trimmedTerm, language: model.pair.source) } label: {
                        Image(systemName: "speaker.wave.2.fill")
                    }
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
                TextField(L10n.QuickAdd.translationPlaceholder,
                          text: Binding(get: { model.translation }, set: model.setTranslation))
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
        .animation(.easeOut(duration: 0.15), value: model.trimmedTerm.isEmpty)
    }

    /// "ES Іспанська [auto] ⇄ UK Українська"
    private var languageBar: some View {
        HStack(spacing: 6) {
            LanguageMenu(
                selection: Binding(get: { model.pair.source }, set: model.setSource),
                languages: model.translator.supportedLanguages,
                detected: model.sourceDetected,
                onDetect: model.detectAgain)
            Button(action: model.swap) {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(Color.primary.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help(L10n.QuickAdd.swap)
            LanguageMenu(
                selection: Binding(get: { model.pair.target }, set: model.setTarget),
                languages: model.translator.supportedLanguages)
            Spacer(minLength: 0)
        }
        .background(MenuTrackingObserver { model.isChoosingLanguage = $0 })
    }

    @ViewBuilder
    private var statusLine: some View {
        if let existing = model.existing {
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
                model.requestPackDownload()
                onClose()
                actions.openDictionary()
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
                Text(L10n.QuickAdd.footer(words: model.store.words.count, learned: model.store.learnedCount))
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            Spacer()
            Button(action: save) {
                Label(model.existing == nil ? L10n.QuickAdd.add : L10n.QuickAdd.update,
                      systemImage: model.existing == nil ? "plus" : "arrow.triangle.2.circlepath")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(model.trimmedTerm.isEmpty)
        }
    }

    private var cardBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return ZStack {
            shape
                .fill(Color(nsColor: .windowBackgroundColor))
                .shadow(color: Palette.indigo.opacity(0.28), radius: 34, x: 0, y: 18)
                .shadow(color: .black.opacity(0.22), radius: 10, x: 0, y: 5)
            if isSnapshot {
                shape.fill(Color(nsColor: .textBackgroundColor).opacity(0.96)) // a behind-window blur can't be captured off-screen
            } else {
                VisualEffect(material: .popover, blending: .behindWindow, cornerRadius: 24)
            }
            shape.fill(LinearGradient(
                colors: [Palette.indigo.opacity(0.12), Palette.violet.opacity(0.05), .clear],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            shape.strokeBorder(GlassEdge(strength: 0.55), lineWidth: 1)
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
                Text(model.trimmedTerm).foregroundStyle(.secondary)
            }
        }
        .transition(.scale(scale: 0.92).combined(with: .opacity))
    }

    private func save() {
        var saved = false
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { saved = model.save() }
        guard saved else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { onClose() }
    }
}

/// Reports when a menu (e.g. a language picker) opens or closes, so the floating panel doesn't hide meanwhile.
private struct MenuTrackingObserver: NSViewRepresentable {
    var onChange: (Bool) -> Void

    func makeNSView(context: Context) -> NSView {
        context.coordinator.observe(onChange)
        return NSView()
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
