import SwiftUI
import UI

/// The "31% learned" ring in the header.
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

/// A number with an icon: "13 words".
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

/// What the list shows when there's nothing to list.
struct EmptyDictionaryView: View {
    enum State { case empty, noResults, nothingLearned, allLearned }

    var state: State

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Palette.accent)
                .frame(width: 96, height: 96)
                .glassCard(radius: 30, lifted: true)
            Text(title)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
        }
    }

    private var symbol: String {
        switch state {
        case .empty: "text.book.closed"
        case .noResults: "magnifyingglass"
        case .nothingLearned: "trophy"
        case .allLearned: "party.popper"
        }
    }

    private var title: String {
        switch state {
        case .empty: L10n.Dictionary.emptyTitle
        case .noResults: L10n.Dictionary.emptySearchTitle
        case .nothingLearned: L10n.Dictionary.emptyLearnedTitle
        case .allLearned: L10n.Dictionary.emptyDoneTitle
        }
    }

    private var subtitle: String {
        switch state {
        case .empty: L10n.Dictionary.emptyBody
        case .noResults: L10n.Dictionary.emptySearchBody
        case .nothingLearned: L10n.Dictionary.emptyLearnedBody
        case .allLearned: L10n.Dictionary.emptyDoneBody
        }
    }
}
