import SwiftUI
import AppKit

enum Palette {
    static let indigo = Color(red: 0.36, green: 0.36, blue: 0.97)
    static let violet = Color(red: 0.61, green: 0.36, blue: 0.96)
    static let pink   = Color(red: 0.93, green: 0.38, blue: 0.64)
    static let mint   = Color(red: 0.13, green: 0.77, blue: 0.55)
    static let teal   = Color(red: 0.10, green: 0.68, blue: 0.78)
    static let amber  = Color(red: 0.97, green: 0.62, blue: 0.16)

    static let accent = LinearGradient(colors: [indigo, violet], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let learned = LinearGradient(colors: [mint, teal], startPoint: .topLeading, endPoint: .bottomTrailing)
}

/// NSVisualEffectView with rounded corners (blurs whatever is behind the window).
struct VisualEffect: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blending: NSVisualEffectView.BlendingMode = .behindWindow
    var cornerRadius: CGFloat = 0

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.state = .active
        update(view)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) { update(view) }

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
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(nsColor: .windowBackgroundColor)
                Circle()
                    .fill(Palette.indigo.opacity(scheme == .dark ? 0.45 : 0.30))
                    .frame(width: geo.size.width * 0.8)
                    .blur(radius: 120)
                    .offset(x: -geo.size.width * 0.35, y: -geo.size.height * 0.40)
                Circle()
                    .fill(Palette.violet.opacity(scheme == .dark ? 0.35 : 0.22))
                    .frame(width: geo.size.width * 0.7)
                    .blur(radius: 130)
                    .offset(x: geo.size.width * 0.40, y: geo.size.height * 0.05)
                Circle()
                    .fill(Palette.mint.opacity(scheme == .dark ? 0.20 : 0.16))
                    .frame(width: geo.size.width * 0.55)
                    .blur(radius: 120)
                    .offset(x: -geo.size.width * 0.15, y: geo.size.height * 0.50)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }
}

/// A card with a frosted-glass background, a subtle edge highlight and a soft shadow.
struct GlassCard: ViewModifier {
    var radius: CGFloat = 16
    var lifted = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(.regularMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(lifted ? 0.14 : 0.07), radius: lifted ? 16 : 8, x: 0, y: lifted ? 8 : 3)
    }
}

extension View {
    func glassCard(radius: CGFloat = 16, lifted: Bool = false) -> some View {
        modifier(GlassCard(radius: radius, lifted: lifted))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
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

struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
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
struct IconTile: View {
    var symbol: String
    var size: CGFloat = 36

    var body: some View {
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

struct KeyHint: View {
    var key: String
    var label: LocalizedStringKey

    var body: some View {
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
