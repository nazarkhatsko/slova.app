import SwiftUI
import Core
import UI
import DictionaryFeature
import QuizFeature

/// Which part of the main window is showing.
@MainActor
@Observable
final class MainNavigation {
    enum Section: Hashable { case dictionary, quiz }

    var section: Section

    init(_ section: Section = .dictionary) {
        self.section = section
    }
}

/// The main window: the dictionary and the quiz, switched from the title bar.
struct MainView: View {
    @Bindable var navigation: MainNavigation
    var quizModel: QuizModel
    var dictionary = DictionaryView()

    var body: some View {
        ZStack(alignment: .top) {
            switch navigation.section {
            case .dictionary:
                dictionary.transition(.opacity)
            case .quiz:
                QuizView(model: quizModel).transition(.opacity)
            }
            SectionSwitcher(section: $navigation.section)
                .padding(.top, 7)
        }
        .frame(minWidth: 600, minHeight: 660)
        .animation(.easeInOut(duration: 0.2), value: navigation.section)
    }
}

/// "Dictionary | Quiz" in the title bar, ⌘1 and ⌘2.
private struct SectionSwitcher: View {
    @Binding var section: MainNavigation.Section
    @Environment(WordStore.self) private var store
    @Namespace private var selection

    var body: some View {
        HStack(spacing: 2) {
            item(.dictionary, title: L10n.Main.dictionary, symbol: "character.book.closed.fill", key: "1",
                 help: L10n.Main.dictionaryHelp)
            item(.quiz, title: L10n.Quiz.title, symbol: "rectangle.on.rectangle.angled", key: "2",
                 help: L10n.Dictionary.quizHelp, badge: store.dueCount())
        }
        .padding(2)
        .glassCapsule()
    }

    private func item(_ value: MainNavigation.Section, title: String, symbol: String, key: KeyEquivalent,
                      help: String, badge: Int = 0) -> some View {
        let selected = section == value
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { section = value }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 10, weight: .semibold))
                Text(title)
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4).frame(minWidth: 15, minHeight: 15)
                        .background(Capsule().fill(selected ? Color.white.opacity(0.25) : Palette.pink))
                }
            }
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(selected ? .white : .secondary)
            .padding(.horizontal, 12)
            .frame(height: 24)
            .background {
                if selected {
                    Capsule().fill(Palette.accent)
                        .shadow(color: Palette.indigo.opacity(0.3), radius: 4, y: 2)
                        .matchedGeometryEffect(id: "section", in: selection)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .keyboardShortcut(key, modifiers: .command)
        .help(help)
    }
}
