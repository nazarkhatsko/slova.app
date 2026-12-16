import SwiftUI
import Core
import Platform
import UI
import Translation

/// The dictionary window: stats, filters and the checklist of words.
public struct DictionaryView: View {
    @Environment(WordStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @Environment(TranslationService.self) private var translator
    @Environment(\.appActions) private var actions

    @State private var filter: WordFilter
    @State private var query = ""
    /// nil = all languages
    @State private var language: String?
    @State private var hideTranslations: Bool
    @State private var editing: Word?
    @State private var downloadConfig: TranslationSession.Configuration?
    @Namespace private var segment

    public init(initialFilter: WordFilter = .toLearn, hideTranslations: Bool = false) {
        _filter = State(initialValue: initialFilter)
        _hideTranslations = State(initialValue: hideTranslations)
    }

    public var body: some View {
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
            do { try await session.prepareTranslation() } catch { NSLog("Slova: \(error)") }
            if let pair = translator.pendingDownload { _ = await translator.status(for: pair, refresh: true) }
        }
        .task {
            // Offer the language pack for the pair the user works with most.
            await translator.loadSupportedLanguages()
            await translator.offerDownloadIfNeeded(for: preferences.mainPair(store: store))
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            IconTile(symbol: "character.book.closed.fill", size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "Slova")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text(L10n.Dictionary.subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            ProgressRing(progress: store.progress, caption: L10n.Dictionary.progress)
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

            Button { actions.openQuiz() } label: {
                Image(systemName: "rectangle.on.rectangle.angled")
            }
            .buttonStyle(IconButtonStyle())
            .overlay(alignment: .topTrailing) {
                let due = store.dueCount()
                if due > 0 {
                    Text("\(due)")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4).frame(minWidth: 15, minHeight: 15)
                        .background(Capsule().fill(Palette.pink))
                        .offset(x: 5, y: -5)
                }
            }
            .help(L10n.Dictionary.quizHelp)

            Button { actions.openQuickAdd(nil) } label: {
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
                        Text("\(store.count(for: item))")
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
        .glassCapsule()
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
        .glassCapsule()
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
            .glassCapsule()
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(language.map { Languages.name($0) } ?? L10n.Dictionary.allLanguages)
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

    // MARK: List

    @ViewBuilder
    private var list: some View {
        let items = store.words(filter: filter, language: language, query: query)
        if items.isEmpty {
            EmptyDictionaryView(state: emptyState).frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            let showLanguages = store.mixesLanguages
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(items) { word in
                        WordRow(
                            word: word,
                            hideTranslation: hideTranslations,
                            showLanguages: showLanguages,
                            onToggle: {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { store.toggleLearned(word.id) }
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

    private var emptyState: EmptyDictionaryView.State {
        if !query.isEmpty { return .noResults }
        switch filter {
        case .learned: return .nothingLearned
        case .toLearn where !store.words.isEmpty: return .allLearned
        default: return .empty
        }
    }
}
