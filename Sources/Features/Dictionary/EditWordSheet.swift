import SwiftUI
import Core
import Platform
import UI

/// Edits a word: text, languages, note, learned.
struct EditWordSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(WordStore.self) private var store
    @Environment(TranslationService.self) private var translator
    @State var word: Word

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
                labeled(L10n.Edit.note) {
                    TextField(L10n.Edit.notePlaceholder, text: $word.note, axis: .vertical).lineLimit(2...4)
                }
                Toggle(L10n.Edit.learned, isOn: Binding(get: { word.learned }, set: { word.setLearned($0) }))
                    .toggleStyle(.switch)
                    .padding(.top, 4)
            }
            HStack {
                Button(L10n.Common.delete, role: .destructive) {
                    store.delete(word.id)
                    dismiss()
                }
                Spacer()
                Button(L10n.Common.cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(L10n.Common.save) {
                    store.update(word)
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
