import SwiftUI
import Core
import UI

/// One word in the checklist.
struct WordRow: View {
    let word: Word
    let hideTranslation: Bool
    /// Show the "ES → UK" tag (when the dictionary mixes languages).
    var showLanguages = false
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @Environment(\.speak) private var speak
    @Environment(\.isSnapshot) private var isSnapshot
    @State private var hover = false

    /// Translations are blurred in self-test mode until hovered (and drawn as placeholders in screenshots).
    private var hidden: Bool { hideTranslation && !hover }

    var body: some View {
        HStack(spacing: 14) {
            CheckToggle(isOn: word.learned, action: onToggle)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(word.term)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(word.learned ? .secondary : .primary)
                        .strikethrough(word.learned, color: .secondary.opacity(0.6))
                    if showLanguages { languageTag }
                }
                (word.translation.isEmpty ? Text(L10n.Dictionary.noTranslation) : Text(word.translation))
                    .font(.system(size: 14))
                    .foregroundStyle(word.translation.isEmpty ? .tertiary : .secondary)
                    .hiddenAnswer(hidden, blur: 6, placeholder: isSnapshot)
                if !word.note.isEmpty {
                    Text(word.note)
                        .font(.system(size: 12))
                        .italic()
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                        .hiddenAnswer(hidden, blur: 4, placeholder: isSnapshot)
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
                    Button { speak(word.term, language: word.sourceLanguage) } label: { Image(systemName: "speaker.wave.2.fill") }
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
            Button(L10n.Common.pronounce) { speak(word.term, language: word.sourceLanguage) }
            Button(L10n.Dictionary.editEllipsis, action: onEdit)
            Divider()
            Button(L10n.Common.delete, role: .destructive, action: onDelete)
        }
    }

    private var languageTag: some View {
        Text("\(Languages.badge(word.sourceLanguage)) → \(Languages.badge(word.targetLanguage))")
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .foregroundStyle(Palette.violet)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Capsule().fill(Palette.violet.opacity(0.1)))
            .help("\(Languages.name(word.sourceLanguage)) → \(Languages.name(word.targetLanguage))")
    }
}

private extension View {
    /// Blurs the text; snapshots can't capture the blur, so they show placeholder bars instead.
    func hiddenAnswer(_ hidden: Bool, blur: CGFloat, placeholder: Bool) -> some View {
        self.blur(radius: hidden ? blur : 0)
            .redacted(reason: hidden && placeholder ? .placeholder : [])
    }
}

/// The round checkbox: tick a word once it sticks.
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
