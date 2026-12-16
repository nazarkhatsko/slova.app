import SwiftUI
import AppKit
import Core

public enum Palette {
    public static let indigo = Color(red: 0.36, green: 0.36, blue: 0.97)
    public static let violet = Color(red: 0.61, green: 0.36, blue: 0.96)
    public static let pink   = Color(red: 0.93, green: 0.38, blue: 0.64)
    public static let mint   = Color(red: 0.13, green: 0.77, blue: 0.55)
    public static let teal   = Color(red: 0.10, green: 0.68, blue: 0.78)
    public static let amber  = Color(red: 0.97, green: 0.62, blue: 0.16)

    public static let accent = LinearGradient(colors: [indigo, violet], startPoint: .topLeading, endPoint: .bottomTrailing)
    public static let learned = LinearGradient(colors: [mint, teal], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Frosted glass for cards and controls.
    public static var glass: GlassStyle { GlassStyle() }
}

/// Frosted glass: a material on screen, a flat fill in off-screen snapshots (which can't capture materials).
public struct GlassStyle: ShapeStyle {
    public func resolve(in environment: EnvironmentValues) -> some ShapeStyle {
        environment.isSnapshot
            ? AnyShapeStyle(Color(nsColor: .textBackgroundColor).opacity(0.72))
            : AnyShapeStyle(.regularMaterial)
    }
}

/// NSVisualEffectView with rounded corners (blurs whatever is behind the window).
public struct VisualEffect: NSViewRepresentable {
    public var material: NSVisualEffectView.Material
    public var blending: NSVisualEffectView.BlendingMode
    public var cornerRadius: CGFloat

    public init(material: NSVisualEffectView.Material = .hudWindow,
                blending: NSVisualEffectView.BlendingMode = .behindWindow, cornerRadius: CGFloat = 0) {
        self.material = material
        self.blending = blending
        self.cornerRadius = cornerRadius
    }

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.state = .active
        update(view)
        return view
    }

    public func updateNSView(_ view: NSVisualEffectView, context: Context) { update(view) }

    private func update(_ view: NSVisualEffectView) {
        view.material = material
        view.blendingMode = blending
        view.maskImage = cornerRadius > 0 ? Self.mask(cornerRadius) : nil
    }

    private static func mask(_ radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}

/// Soft colored blobs in the background that add depth.
public struct AmbientBackground: View {
    @Environment(\.colorScheme) private var scheme

    public init() {}

    public var body: some View {
        GeometryReader { geo in
            let size = max(geo.size.width, geo.size.height)
            ZStack {
                Color(nsColor: .windowBackgroundColor)
                blob(Palette.indigo, opacity: scheme == .dark ? 0.50 : 0.34, at: UnitPoint(x: 0.05, y: 0.0), radius: size * 0.75)
                blob(Palette.violet, opacity: scheme == .dark ? 0.40 : 0.26, at: UnitPoint(x: 1.0, y: 0.45), radius: size * 0.65)
                blob(Palette.mint, opacity: scheme == .dark ? 0.24 : 0.18, at: UnitPoint(x: 0.25, y: 1.0), radius: size * 0.55)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }

    /// A soft colored glow: a radial gradient fading to clear (no blur filter needed).
    private func blob(_ color: Color, opacity: Double, at center: UnitPoint, radius: CGFloat) -> some View {
        RadialGradient(
            colors: [color.opacity(opacity), color.opacity(opacity * 0.45), color.opacity(0)],
            center: center, startRadius: 0, endRadius: radius
        )
    }
}

/// The light edge on glass surfaces: brighter on top, softer in dark mode.
public struct GlassEdge: ShapeStyle {
    public var strength: Double

    public init(strength: Double = 0.45) { self.strength = strength }

    public func resolve(in environment: EnvironmentValues) -> LinearGradient {
        let top = environment.colorScheme == .dark ? strength * 0.36 : strength
        return LinearGradient(colors: [.white.opacity(top), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom)
    }
}

/// A card with a frosted-glass background, a subtle edge highlight and a soft shadow.
public struct GlassCard: ViewModifier {
    var radius: CGFloat = 16
    var lifted = false
    @Environment(\.colorScheme) private var scheme

    public func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Palette.glass))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(GlassEdge(), lineWidth: 1))
            .shadow(color: .black.opacity((lifted ? 0.14 : 0.07) * (scheme == .dark ? 2.5 : 1)),
                    radius: lifted ? 16 : 8, x: 0, y: lifted ? 8 : 3)
    }
}

extension View {
    public func glassCard(radius: CGFloat = 16, lifted: Bool = false) -> some View {
        modifier(GlassCard(radius: radius, lifted: lifted))
    }

    /// A capsule of glass with a hairline border, for toolbar controls.
    public func glassCapsule() -> some View {
        background(Capsule().fill(Palette.glass))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.07)))
    }
}

public struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(Palette.accent)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1))
            )
            .shadow(color: Palette.indigo.opacity(isEnabled ? 0.45 : 0), radius: 10, x: 0, y: 5)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

public struct IconButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.secondary)
            .frame(width: 28, height: 28)
            .background(Circle().fill(Color.primary.opacity(configuration.isPressed ? 0.14 : 0.06)))
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
    }
}

/// A gradient tile with a symbol (matches the app icon).
public struct IconTile: View {
    var symbol: String
    var size: CGFloat

    public init(symbol: String, size: CGFloat = 36) {
        self.symbol = symbol
        self.size = size
    }

    public var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(Palette.accent)
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .strokeBorder(.white.opacity(0.3), lineWidth: 1)
            )
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: size * 0.48, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
            )
            .frame(width: size, height: size)
            .shadow(color: Palette.indigo.opacity(0.4), radius: 8, x: 0, y: 4)
    }
}

/// A keycap: "⌥".
public struct KeyCap: View {
    var key: String

    public init(_ key: String) { self.key = key }

    public var body: some View {
        Text(key)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .frame(minWidth: 20)
            .padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.07)))
            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.primary.opacity(0.12)))
    }
}

/// A small key and what it does: "⏎ save".
public struct KeyHint: View {
    var key: String
    var label: String

    public init(key: String, label: String) {
        self.key = key
        self.label = label
    }

    public var body: some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.primary.opacity(0.12)))
            Text(label).font(.system(size: 11))
        }
        .foregroundStyle(.secondary)
    }
}

/// A gradient ring with a percentage: "31% learned".
public struct ProgressRing: View {
    var progress: Double
    var caption: String

    public init(progress: Double, caption: String) {
        self.progress = progress
        self.caption = caption
    }

    public var body: some View {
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
                Text(caption)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
    }
}

// MARK: - Languages

/// A compact language chip with a menu: "ES  Іспанська ▾". Used in the quick-add panel and the edit sheet.
public struct LanguageMenu: View {
    @Binding var selection: String
    var languages: [String]
    var detected: Bool
    /// Adds a "Detect automatically" item.
    var onDetect: (() -> Void)?

    public init(selection: Binding<String>, languages: [String], detected: Bool = false, onDetect: (() -> Void)? = nil) {
        _selection = selection
        self.languages = languages
        self.detected = detected
        self.onDetect = onDetect
    }

    public var body: some View {
        Menu {
            if let onDetect {
                Button { onDetect() } label: { Label(L10n.Common.detectAutomatically, systemImage: "sparkles") }
                Divider()
            }
            ForEach(languages, id: \.self) { code in
                Button { selection = code } label: {
                    if code == selection { Label(Languages.name(code), systemImage: "checkmark") } else { Text(Languages.name(code)) }
                }
            }
        } label: {
            HStack(spacing: 6) {
                LanguageBadge(code: selection)
                Text(Languages.name(selection))
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                if detected {
                    Text(L10n.QuickAdd.detected)
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.violet)
                        .padding(.horizontal, 5).padding(.vertical, 1)
                        .background(Capsule().fill(Palette.violet.opacity(0.12)))
                        .help(L10n.QuickAdd.detectedHelp)
                }
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.leading, 4).padding(.trailing, 9).padding(.vertical, 4)
            .background(Capsule().fill(Palette.glass))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08)))
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

/// A short language code in a gradient pill: "ES".
public struct LanguageBadge: View {
    var code: String
    var size: CGFloat

    public init(code: String, size: CGFloat = 10) {
        self.code = code
        self.size = size
    }

    public var body: some View {
        Text(Languages.badge(code))
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, size * 0.55)
            .padding(.vertical, size * 0.25)
            .background(Capsule().fill(Palette.accent))
    }
}

// MARK: - Model presentation

extension WordFilter {
    public var title: String {
        switch self {
        case .toLearn: L10n.Dictionary.filterLearning
        case .learned: L10n.Dictionary.filterLearned
        case .all: L10n.Dictionary.filterAll
        }
    }
}

extension Appearance {
    public var title: String {
        switch self {
        case .system: L10n.Settings.appearanceSystem
        case .light: L10n.Settings.appearanceLight
        case .dark: L10n.Settings.appearanceDark
        }
    }

    public var symbol: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }
}
