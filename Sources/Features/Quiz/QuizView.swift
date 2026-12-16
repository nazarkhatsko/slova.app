import SwiftUI
import Core
import UI

/// The quiz window: flashcards (flip and grade yourself) or multiple choice.
public struct QuizView: View {
    public static let size = CGSize(width: 600, height: 680)

    @Bindable var model: QuizModel
    @Environment(WordStore.self) private var store

    public init(model: QuizModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            AmbientBackground()
            VStack(alignment: .leading, spacing: 20) {
                header
                Group {
                    switch model.phase {
                    case .start: QuizStartView(model: model)
                    case .question: QuizQuestionView(model: model)
                    case .results: QuizResultsView(model: model)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }
            .padding(.horizontal, 28)
            .padding(.top, 40)
            .padding(.bottom, 24)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: model.phase)
    }

    private var header: some View {
        HStack(spacing: 14) {
            IconTile(symbol: "rectangle.on.rectangle.angled", size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.Quiz.title)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text(L10n.Quiz.subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if model.phase == .question, let session = model.session {
                Text(L10n.Quiz.progress(min(session.index + 1, session.questions.count), of: session.questions.count))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .glassCapsule()
            }
        }
    }
}

// MARK: - Start

private struct QuizStartView: View {
    @Bindable var model: QuizModel
    @Environment(WordStore.self) private var store

    var body: some View {
        let due = store.dueCount()
        VStack(spacing: 18) {
            if store.quizzableCount == 0 {
                Spacer()
                message(symbol: "rectangle.stack.badge.plus", title: L10n.Quiz.emptyTitle, body: L10n.Quiz.emptyBody)
                Spacer()
            } else {
                HStack(spacing: 12) {
                    ModeTile(mode: .cards, symbol: "rectangle.on.rectangle.angled",
                             title: L10n.Quiz.modeCards, hint: L10n.Quiz.modeCardsHint, selection: $model.mode)
                    ModeTile(mode: .choice, symbol: "square.grid.2x2",
                             title: L10n.Quiz.modeChoice, hint: L10n.Quiz.modeChoiceHint, selection: $model.mode)
                }
                Spacer(minLength: 0)
                if due > 0 {
                    VStack(spacing: 6) {
                        Text("\(due)")
                            .font(.system(size: 64, weight: .heavy, design: .rounded))
                            .foregroundStyle(Palette.accent)
                            .contentTransition(.numericText())
                        Text(L10n.Quiz.due(due))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    Button { model.start() } label: {
                        Label(L10n.Quiz.start, systemImage: "play.fill").padding(.horizontal, 18)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                } else {
                    message(symbol: "checkmark.seal", title: L10n.Quiz.caughtUpTitle, body: L10n.Quiz.caughtUpBody)
                    Button { model.start(includeNotDue: true) } label: {
                        Label(L10n.Quiz.practiceAnyway, systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                }
                Spacer(minLength: 0)
                Text(L10n.Quiz.howItWorks)
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 440)
            }
        }
    }

    private func message(symbol: String, title: String, body: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Palette.accent)
                .frame(width: 88, height: 88)
                .glassCard(radius: 28, lifted: true)
            Text(title).font(.system(size: 17, weight: .semibold, design: .rounded))
            Text(body)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)
        }
    }
}

/// A selectable card for a quiz mode.
private struct ModeTile: View {
    var mode: QuizSession.Mode
    var symbol: String
    var title: String
    var hint: String
    @Binding var selection: QuizSession.Mode

    var body: some View {
        let selected = selection == mode
        Button { withAnimation(.spring(response: 0.3)) { selection = mode } } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(selected ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(.secondary))
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(.tertiary))
                }
                Text(title).font(.system(size: 14, weight: .semibold, design: .rounded))
                Text(hint)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(radius: 16, lifted: selected)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Palette.accent, lineWidth: selected ? 2 : 0)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Question

private struct QuizQuestionView: View {
    @Bindable var model: QuizModel
    @Environment(\.speak) private var speak

    var body: some View {
        if let question = model.current, let session = model.session {
            VStack(spacing: 18) {
                ProgressBar(progress: session.progress)
                card(question)
                    .id(question.id)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                if question.isChoice {
                    choices(question)
                } else {
                    cardControls
                }
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: question.id)
        }
    }

    private func card(_ question: QuizSession.Question) -> some View {
        let word = question.word
        return VStack(spacing: 14) {
            HStack {
                LanguageBadge(code: word.sourceLanguage, size: 11)
                Spacer()
                Button { speak(word.term, language: word.sourceLanguage) } label: { Image(systemName: "speaker.wave.2.fill") }
                    .buttonStyle(IconButtonStyle())
                    .help(L10n.Common.pronounce)
            }
            Spacer(minLength: 0)
            Text(word.term)
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
            if model.revealed {
                VStack(spacing: 8) {
                    Divider().frame(width: 80)
                    HStack(spacing: 8) {
                        LanguageBadge(code: word.targetLanguage, size: 9)
                        Text(word.translation)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(Palette.accent)
                    }
                    if !word.note.isEmpty {
                        Text(word.note)
                            .font(.system(size: 13))
                            .italic()
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                    }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if let correct = model.pickedCorrectly {
                feedback(correct: correct, answer: word.translation)
                    .transition(.scale.combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .frame(height: 280)
        .glassCard(radius: 24, lifted: true)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: model.revealed)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: model.picked)
    }

    private func feedback(correct: Bool, answer: String) -> some View {
        Label(correct ? L10n.Quiz.correct : L10n.Quiz.answerWas(answer),
              systemImage: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(correct ? Palette.mint : Palette.pink)
    }

    // MARK: Cards mode

    @ViewBuilder
    private var cardControls: some View {
        if model.revealed {
            HStack(spacing: 12) {
                AnswerButton(title: L10n.Quiz.forgot, symbol: "xmark", key: "←", tint: Palette.pink) {
                    model.answer(remembered: false)
                }
                .keyboardShortcut(.leftArrow, modifiers: [])
                AnswerButton(title: L10n.Quiz.remembered, symbol: "checkmark", key: "→", tint: Palette.mint) {
                    model.answer(remembered: true)
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
            }
        } else {
            VStack(spacing: 10) {
                Button(action: model.reveal) {
                    Label(L10n.Quiz.reveal, systemImage: "eye")
                        .padding(.horizontal, 18)
                }
                .buttonStyle(PrimaryButtonStyle())
                .keyboardShortcut(.space, modifiers: [])
                KeyHint(key: "space", label: L10n.Quiz.hintFlip)
            }
            .frame(height: 64)
        }
    }

    // MARK: Choice mode

    private func choices(_ question: QuizSession.Question) -> some View {
        VStack(spacing: 10) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                    ChoiceButton(number: index + 1, text: option, state: state(of: option, in: question)) {
                        model.pick(option)
                    }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [])
                }
            }
            HStack {
                KeyHint(key: "1–4", label: L10n.Quiz.hintPick)
                Spacer()
                if model.pickedCorrectly == false {
                    Button(L10n.Quiz.next, action: model.next)
                        .buttonStyle(PrimaryButtonStyle())
                        .keyboardShortcut(.defaultAction)
                }
            }
            .frame(height: 34)
        }
    }

    private func state(of option: String, in question: QuizSession.Question) -> ChoiceButton.State {
        guard let picked = model.picked else { return .idle }
        if option == question.word.translation { return .right }
        return option == picked ? .wrong : .dimmed
    }
}

/// A slim gradient bar for the way through the deck.
private struct ProgressBar: View {
    var progress: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(Palette.accent)
                    .frame(width: max(8, geo.size.width * progress))
                    .shadow(color: Palette.violet.opacity(0.4), radius: 4)
            }
        }
        .frame(height: 6)
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: progress)
    }
}

/// "Forgot ←" / "Remembered →"
private struct AnswerButton: View {
    var title: String
    var symbol: String
    var key: String
    var tint: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 14, weight: .bold))
                Text(title).font(.system(size: 15, weight: .semibold, design: .rounded))
                Text(key).font(.system(size: 11, weight: .semibold)).opacity(0.6)
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(tint.opacity(0.12)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(tint.opacity(0.35)))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

/// One of four translations.
private struct ChoiceButton: View {
    enum State { case idle, right, wrong, dimmed }

    var number: Int
    var text: String
    var state: State
    var action: () -> Void
    @SwiftUI.State private var hover = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text("\(number)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(Color.primary.opacity(0.07)))
                Text(text)
                    .font(.system(size: 15, weight: .medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                switch state {
                case .right: Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.mint)
                case .wrong: Image(systemName: "xmark.circle.fill").foregroundStyle(Palette.pink)
                default: EmptyView()
                }
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
            .glassCard(radius: 14, lifted: hover && state == .idle)
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(border, lineWidth: 2))
            .opacity(state == .dimmed ? 0.5 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .allowsHitTesting(state == .idle) // not .disabled: that would grey out the right answer too
        .onHover { hover = $0 }
        .animation(.easeOut(duration: 0.2), value: state)
    }

    private var border: Color {
        switch state {
        case .right: Palette.mint
        case .wrong: Palette.pink
        default: .clear
        }
    }
}

// MARK: - Results

private struct QuizResultsView: View {
    @Bindable var model: QuizModel

    var body: some View {
        if let session = model.session {
            VStack(spacing: 20) {
                ProgressRing(progress: session.score, caption: L10n.Quiz.resultsRemembered)
                    .frame(width: 110, height: 110)
                Text(L10n.Quiz.resultsTitle)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                HStack(spacing: 12) {
                    count(session.remembered.count, L10n.Quiz.resultsRemembered, Palette.mint, "checkmark")
                    count(session.missed.count, L10n.Quiz.resultsMissed, Palette.pink, "arrow.counterclockwise")
                }
                if session.missed.isEmpty {
                    Text(L10n.Quiz.resultsPerfect)
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                } else {
                    missedList(session.missed)
                }
                Spacer(minLength: 0)
                HStack(spacing: 12) {
                    if !session.missed.isEmpty {
                        Button(L10n.Quiz.repeatMissed, action: model.repeatMissed)
                            .buttonStyle(PrimaryButtonStyle())
                            .keyboardShortcut(.defaultAction)
                    }
                    Button(L10n.Quiz.done, action: model.finish)
                        .controlSize(.large)
                        .keyboardShortcut(session.missed.isEmpty ? .defaultAction : .cancelAction)
                }
            }
        }
    }

    private func count(_ value: Int, _ label: String, _ tint: Color, _ symbol: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 13, weight: .bold)).foregroundStyle(tint)
            Text("\(value)").font(.system(size: 18, weight: .bold, design: .rounded))
            Text(label).font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .glassCapsule()
    }

    private func missedList(_ words: [Word]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.Quiz.resultsMissedHeader)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(words) { word in
                        HStack {
                            Text(word.term).font(.system(size: 14, weight: .semibold, design: .rounded))
                            Spacer()
                            Text(word.translation).font(.system(size: 13)).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .glassCard(radius: 12)
                    }
                }
                .padding(2)
            }
            .frame(maxHeight: 170)
        }
        .frame(maxWidth: 440)
    }
}
