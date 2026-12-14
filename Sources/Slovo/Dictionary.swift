import AppKit
import SwiftUI
import Translation

// MARK: - Window

@MainActor
final class DictionaryWindowController: NSObject, NSWindowDelegate {
    static let shared = DictionaryWindowController()

    private var window: NSWindow?
    var isVisible: Bool { window?.isVisible ?? false }

    func show() {
        let window = self.window ?? makeWindow()
        AppActivation.windowOpened()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func windowWillClose(_ notification: Notification) {
        AppActivation.windowClosed()
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 720, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        window.title = "Slovo"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 560, height: 560)
        window.contentView = NSHostingView(rootView: DictionaryView())
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("SlovoDictionary")
        self.window = window
        return window
    }
}

// MARK: - Dictionary

enum WordFilter: String, CaseIterable, Identifiable {
    case toLearn, learned, all
    var id: String { rawValue }

    var title: String {
        switch self {
        case .toLearn: L10n.Dictionary.filterLearning
        case .learned: L10n.Dictionary.filterLearned
        case .all: L10n.Dictionary.filterAll
        }
    }
}

struct DictionaryView: View {
    @ObservedObject private var store = WordStore.shared
    @ObservedObject private var translator = TranslatorState.shared

    @State private var filter: WordFilter
    @State private var query = ""
    /// nil = all languages
    @State private var language: String?
    @State private var hideTranslations: Bool
    @State private var editing: Word?
    @State private var downloadConfig: TranslationSession.Configuration?
    @Namespace private var segment

    init(initialFilter: WordFilter = .toLearn, hideTranslations: Bool = false) {
        _filter = State(initialValue: initialFilter)
        _hideTranslations = State(initialValue: hideTranslations)
    }

    private var filtered: [Word] {
        let q = WordStore.normalize(query)
        return store.words
            .filter {
                switch filter {
                case .toLearn: !$0.learned
                case .learned: $0.learned
                case .all: true
                }
            }
            .filter { language == nil || $0.sourceLanguage == language }
            .filter {
                q.isEmpty
                    || WordStore.normalize($0.term).contains(q)
                    || WordStore.normalize($0.translation).contains(q)
            }
            .sorted {
                if filter == .all, $0.learned != $1.learned { return !$0.learned }
                if filter == .learned { return ($0.learnedAt ?? .distantPast) > ($1.learnedAt ?? .distantPast) }
                return $0.createdAt > $1.createdAt
            }
    }

    var body: some View {
        ZStack {
            AmbientBackground()
            VStack(alignment: .leading, spacing: 18) {
                header
                stats
                toolbar
                if let pair = translator.pendingDownload { downloadBanner(pair) }
                list
            }
            .padding(.horizontal, 28)
            .padding(.top, 40)
            .padding(.bottom, 16)
        }
        .frame(minWidth: 560, minHeight: 560)
        .sheet(item: $editing) { word in
            EditWordSheet(word: word)
        }
        .translationTask(downloadConfig) { session in
            do { try await session.prepareTranslation() } catch { NSLog("Slovo: \(error)") }
            if let pair = translator.pendingDownload { _ = await translator.status(for: pair, refresh: true) }
        }
        .task { await checkMainPair() }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            IconTile(symbol: "character.book.closed.fill", size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "Slovo")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text(L10n.Dictionary.subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            ProgressRing(progress: store.progress)
                .frame(width: 70, height: 70)
        }
    }

    private var stats: some View {
        HStack(spacing: 12) {
            StatTile(title: L10n.Dictionary.statTotal, value: store.words.count, symbol: "books.vertical.fill",
                     tint: LinearGradient(colors: [Palette.indigo, Palette.violet], startPoint: .top, endPoint: .bottom))
            StatTile(title: L10n.Dictionary.statToLearn, value: store.toLearnCount, symbol: "flame.fill",
                     tint: LinearGradient(colors: [Palette.amber, Palette.pink], startPoint: .top, endPoint: .bottom))
            StatTile(title: L10n.Dictionary.statLearned, value: store.learnedCount, symbol: "checkmark.seal.fill",
                     tint: Palette.learned)
        }
    }

    // MARK: Toolbar

    private var toolbar: some View {
        HStack(spacing: 10) {
            segmentedFilter
            if store.sourceLanguages.count > 1 { languageFilter }
            searchField
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { hideTranslations.toggle() }
            } label: {
                Image(systemName: hideTranslations ? "eye.slash.fill" : "eye.fill")
            }
            .buttonStyle(IconButtonStyle())
            .help(hideTranslations ? L10n.Dictionary.showTranslations : L10n.Dictionary.hideTranslations)

            Button { QuickAddController.shared.show(prefill: nil) } label: {
                Label(L10n.Dictionary.addWord, systemImage: "plus")
            }
            .buttonStyle(PrimaryButtonStyle())
            .keyboardShortcut("n", modifiers: .command)
            .help(L10n.Dictionary.addWordHelp)
        }
    }

    private var segmentedFilter: some View {
        HStack(spacing: 2) {
            ForEach(WordFilter.allCases) { item in
                let selected = item == filter
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { filter = item }
                } label: {
                    HStack(spacing: 5) {
                        Text(item.title)
                        Text("\(count(for: item))")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .padding(.horizontal, 5).padding(.vertical, 1)
                            .background(Capsule().fill(selected ? .white.opacity(0.25) : Color.primary.opacity(0.08)))
                    }
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(selected ? .white : .secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background {
                        if selected {
                            Capsule().fill(Palette.accent)
                                .shadow(color: Palette.indigo.opacity(0.35), radius: 6, y: 3)
                                .matchedGeometryEffect(id: "seg", in: segment)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Capsule().fill(Palette.glass))
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.07)))
        .fixedSize()
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(L10n.Dictionary.search, text: $query).textFieldStyle(.plain)
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain)
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.system(size: 13))
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(Palette.glass))
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.07)))
    }

    /// "All languages ▾" — shown once the dictionary has words in more than one language.
    private var languageFilter: some View {
        Menu {
            Button(L10n.Dictionary.allLanguages) { language = nil }
            Divider()
            ForEach(store.sourceLanguages, id: \.self) { code in
                Button(Languages.name(code)) { language = code }
            }
        } label: {
            HStack(spacing: 5) {
                if let language {
                    LanguageBadge(code: language, size: 9)
                } else {
                    Image(systemName: "globe").foregroundStyle(.secondary)
                }
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold)).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Capsule().fill(Palette.glass))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.07)))
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(language.map(Languages.name) ?? L10n.Dictionary.allLanguages)
    }

    private func downloadBanner(_ pair: LanguagePair) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 18))
                .foregroundStyle(Palette.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.Dictionary.bannerTitle(Languages.name(pair.source), Languages.name(pair.target)))
                    .font(.system(size: 13, weight: .semibold))
                Text(L10n.Dictionary.bannerBody)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(L10n.Common.download) {
                if downloadConfig?.source == pair.configuration.source, downloadConfig?.target == pair.configuration.target {
                    downloadConfig?.invalidate()
                } else {
                    downloadConfig = pair.configuration
                }
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(14)
        .glassCard(radius: 14)
    }

    /// Offers the language pack for the language pair the user works with most.
    private func checkMainPair() async {
        await translator.loadSupportedLanguages()
        guard translator.pendingDownload == nil else { return }
        let settings = AppSettings.shared
        let source = settings.sourceLanguage == AppSettings.automatic
            ? (store.sourceLanguages.first ?? settings.lastSourceLanguage) : settings.sourceLanguage
        let pair = LanguagePair(source: source, target: settings.target(avoiding: source))
        if await translator.status(for: pair) == .supported { translator.pendingDownload = pair }
    }

    // MARK: List

    @ViewBuilder
    private var list: some View {
        let items = filtered
        if items.isEmpty {
            emptyState.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(items) { word in
                        WordRow(
                            word: word,
                            hideTranslation: hideTranslations,
                            showLanguages: store.sourceLanguages.count > 1 || Set(store.words.map(\.targetLanguage)).count > 1,
                            onToggle: {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    store.toggleLearned(word.id)
                                }
                            },
                            onEdit: { editing = word },
                            onDelete: {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { store.delete(word.id) }
                            }
                        )
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .move(edge: .top)),
                            removal: .opacity.combined(with: .scale(scale: 0.96))
                        ))
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 2)
            }
            .scrollIndicators(.never)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: emptySymbol)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Palette.accent)
                .frame(width: 96, height: 96)
                .glassCard(radius: 30, lifted: true)
            Text(emptyTitle)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            Text(emptySubtitle)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
        }
    }

    private var emptySymbol: String {
        if !query.isEmpty { return "magnifyingglass" }
        switch filter {
        case .learned: return "trophy"
        case .toLearn where !store.words.isEmpty: return "party.popper"
        default: return "text.book.closed"
        }
    }

    private var emptyTitle: String {
        if !query.isEmpty { return L10n.Dictionary.emptySearchTitle }
        switch filter {
        case .learned: return L10n.Dictionary.emptyLearnedTitle
        case .toLearn where !store.words.isEmpty: return L10n.Dictionary.emptyDoneTitle
        default: return L10n.Dictionary.emptyTitle
        }
    }

    private var emptySubtitle: String {
        if !query.isEmpty { return L10n.Dictionary.emptySearchBody }
        switch filter {
        case .learned: return L10n.Dictionary.emptyLearnedBody
        case .toLearn where !store.words.isEmpty: return L10n.Dictionary.emptyDoneBody
        default: return L10n.Dictionary.emptyBody
        }
    }

    private func count(for filter: WordFilter) -> Int {
        switch filter {
        case .toLearn: store.toLearnCount
        case .learned: store.learnedCount
        case .all: store.words.count
        }
    }
}

// MARK: - Components

struct ProgressRing: View {
    var progress: Double

    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.08), lineWidth: 8)
            Circle()
                .trim(from: 0, to: max(progress, 0.001))
                .stroke(
                    AngularGradient(colors: [Palette.indigo, Palette.violet, Palette.pink, Palette.indigo], center: .center),
                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: Palette.violet.opacity(0.4), radius: 6)
            VStack(spacing: 0) {
                Text("\(Int((progress * 100).rounded()))%")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                Text(L10n.Dictionary.progress)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
    }
}

struct StatTile<Tint: ShapeStyle>: View {
    var title: String
    var value: Int
    var symbol: String
    var tint: Tint

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(tint)
                .frame(width: 34, height: 34)
                .overlay(Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white))
                .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
            VStack(alignment: .leading, spacing: 0) {
                Text("\(value)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .animation(.spring, value: value)
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .glassCard(radius: 16)
    }
}

struct CheckToggle: View {
    var isOn: Bool
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .strokeBorder(isOn ? Color.clear : Color.primary.opacity(hover ? 0.45 : 0.25), lineWidth: 2)
                    .background(Circle().fill(isOn ? AnyShapeStyle(Palette.learned) : AnyShapeStyle(Color.clear)))
                    .shadow(color: isOn ? Palette.mint.opacity(0.45) : .clear, radius: 6, y: 2)
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(isOn ? .white : Color.primary.opacity(hover ? 0.35 : 0))
                    .scaleEffect(isOn ? 1 : 0.8)
            }
            .frame(width: 26, height: 26)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isOn)
        .help(isOn ? L10n.Dictionary.moveBack : L10n.Dictionary.markLearned)
    }
}

struct WordRow: View {
    let word: Word
    let hideTranslation: Bool
    /// Show the "ES → UK" tag (when the dictionary mixes languages).
    var showLanguages = false
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var hover = false

    var body: some View {
        HStack(spacing: 14) {
            CheckToggle(isOn: word.learned, action: onToggle)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(word.term)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(word.learned ? .secondary : .primary)
                        .strikethrough(word.learned, color: .secondary.opacity(0.6))
                    if showLanguages {
                        Text("\(Languages.badge(word.sourceLanguage)) → \(Languages.badge(word.targetLanguage))")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(Palette.violet)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Capsule().fill(Palette.violet.opacity(0.1)))
                            .help("\(Languages.name(word.sourceLanguage)) → \(Languages.name(word.targetLanguage))")
                    }
                }
                (word.translation.isEmpty ? Text(L10n.Dictionary.noTranslation) : Text(word.translation))
                    .font(.system(size: 14))
                    .foregroundStyle(word.translation.isEmpty ? .tertiary : .secondary)
                    .blur(radius: hideTranslation && !hover ? 6 : 0)
                    .redacted(reason: hideTranslation && DocsRenderer.isRendering ? .placeholder : [])
                if !word.note.isEmpty {
                    Text(word.note)
                        .font(.system(size: 12))
                        .italic()
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                        .blur(radius: hideTranslation && !hover ? 4 : 0)
                        .redacted(reason: hideTranslation && DocsRenderer.isRendering ? .placeholder : [])
                }
            }
            .textSelection(.enabled)

            Spacer(minLength: 8)

            ZStack(alignment: .trailing) {
                Text(word.createdAt, format: .dateTime.day().month(.abbreviated))
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .opacity(hover ? 0 : 1)
                HStack(spacing: 6) {
                    Button { Speaker.say(word.term, language: word.sourceLanguage) } label: { Image(systemName: "speaker.wave.2.fill") }
                        .help(L10n.Common.pronounce)
                    Button(action: onEdit) { Image(systemName: "pencil") }
                        .help(L10n.Common.edit)
                    Button(action: onDelete) { Image(systemName: "trash") }
                        .help(L10n.Common.delete)
                }
                .buttonStyle(IconButtonStyle())
                .opacity(hover ? 1 : 0)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassCard(radius: 16, lifted: hover)
        .overlay(alignment: .leading) {
            Capsule()
                .fill(word.learned ? AnyShapeStyle(Palette.learned) : AnyShapeStyle(Palette.accent))
                .frame(width: 3, height: 26)
                .offset(x: 1)
                .opacity(0.9)
        }
        .scaleEffect(hover ? 1.005 : 1)
        .onHover { h in withAnimation(.easeOut(duration: 0.15)) { hover = h } }
        .onTapGesture(count: 2, perform: onEdit)
        .contextMenu {
            Button(word.learned ? L10n.Dictionary.moveBack : L10n.Dictionary.markLearned, action: onToggle)
            Button(L10n.Common.pronounce) { Speaker.say(word.term, language: word.sourceLanguage) }
            Button(L10n.Dictionary.editEllipsis, action: onEdit)
            Divider()
            Button(L10n.Common.delete, role: .destructive, action: onDelete)
        }
    }
}

struct EditWordSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State var word: Word
    @ObservedObject private var translator = TranslatorState.shared

    private var languages: [String] {
        Languages.sorted(translator.supportedLanguages + [word.sourceLanguage, word.targetLanguage])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                IconTile(symbol: "pencil", size: 32)
                Text(L10n.Edit.title)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
            }
            VStack(alignment: .leading, spacing: 10) {
                labeled(L10n.Edit.word) {
                    HStack {
                        TextField(L10n.Edit.word, text: $word.term)
                        LanguageMenu(selection: $word.sourceLanguage, languages: languages)
                    }
                }
                labeled(L10n.Edit.translation) {
                    HStack {
                        TextField(L10n.Edit.translation, text: $word.translation)
                        LanguageMenu(selection: $word.targetLanguage, languages: languages)
                    }
                }
                labeled(L10n.Edit.note) { TextField(L10n.Edit.notePlaceholder, text: $word.note, axis: .vertical).lineLimit(2...4) }
                Toggle(L10n.Edit.learned, isOn: Binding(
                    get: { word.learned },
                    set: { word.learned = $0; word.learnedAt = $0 ? Date() : nil }
                ))
                .toggleStyle(.switch)
                .padding(.top, 4)
            }
            HStack {
                Button(L10n.Common.delete, role: .destructive) {
                    WordStore.shared.delete(word.id)
                    dismiss()
                }
                Spacer()
                Button(L10n.Common.cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L10n.Common.save) {
                    word.term = word.term.trimmingCharacters(in: .whitespacesAndNewlines)
                    word.translation = word.translation.trimmingCharacters(in: .whitespacesAndNewlines)
                    WordStore.shared.update(word)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
                .disabled(word.term.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private func labeled<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            content()
                .textFieldStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(0.06)))
        }
    }
}
