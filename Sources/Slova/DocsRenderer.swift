import AppKit
import SwiftUI
import DictionaryFeature
import QuickAddFeature
import QuizFeature
import SettingsFeature
import Core
import Platform
import UI

/// Renders the README screenshots with demo data:
///   Slova --render-docs <output-folder> [--dark] [-AppleLanguages "(uk)"]
/// Windows are drawn off-screen into PNGs, so no screen-recording permission is needed.
/// The screens get their own environment — demo words, scratch settings, every language pack
/// "installed" — so the user's data is never read or touched.
@MainActor
enum DocsRenderer {
    private static var dark = false
    private static var appearance: NSAppearance? { NSAppearance(named: dark ? .darkAqua : .aqua) }
    private static var env: AppEnvironment!

    static func run(output: URL, dark: Bool) {
        self.dark = dark
        let demoDir = FileManager.default.temporaryDirectory.appendingPathComponent("slova-docs-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: demoDir, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        writeDemoWords(to: demoDir.appendingPathComponent("words.json"))
        let suite = "slova-docs-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        env = AppEnvironment(
            store: WordStore(directory: demoDir),
            preferences: Preferences(defaults: defaults, defaultTarget: "uk"),
            translator: TranslationService(fixedStatus: .installed),
            interfaceLanguage: InterfaceLanguage(defaults: defaults, domain: suite),
            isSnapshot: true)

        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.appearance = appearance

        DispatchQueue.main.async {
            renderAll(to: output)
            try? FileManager.default.removeItem(at: demoDir)
            UserDefaults.standard.removePersistentDomain(forName: suite)
            exit(0)
        }
        app.run()
    }

    // MARK: Scenes

    private static func renderAll(to output: URL) {
        // 1. Dictionary window (all words)
        let idleQuiz = QuizModel(store: env.store, preferences: env.preferences, seed: 4)
        let dictionary = capture(MainView(navigation: MainNavigation(), quizModel: idleQuiz,
                                          dictionary: DictionaryView(initialFilter: .all)),
                                 size: NSSize(width: 760, height: 820))
        save(framedWindow(dictionary, title: "Slova"), to: output.appendingPathComponent("dictionary.png"))

        // 2. Self-test mode (translations hidden)
        let selfTest = capture(MainView(navigation: MainNavigation(), quizModel: idleQuiz,
                                        dictionary: DictionaryView(initialFilter: .toLearn, hideTranslations: true)),
                               size: NSSize(width: 760, height: 690))
        save(framedWindow(selfTest, title: "Slova"), to: output.appendingPathComponent("self-test.png"))

        // 3b. Quiz: multiple choice, right answer picked
        let quizModel = QuizModel(store: env.store, preferences: env.preferences, seed: 4)
        quizModel.autoAdvance = nil
        quizModel.mode = .choice
        quizModel.start()
        if let answer = quizModel.current?.word.translation { quizModel.pick(answer) }
        let quiz = capture(MainView(navigation: MainNavigation(.quiz), quizModel: quizModel), size: NSSize(width: 760, height: 720))
        save(framedWindow(quiz, title: "Slova"), to: output.appendingPathComponent("quiz.png"))

        // 4. Settings
        let settings = capture(SettingsView().padding(.top, 30), size: NSSize(width: 520, height: 740))
        save(framedWindow(settings, title: "Settings"), to: output.appendingPathComponent("settings.png"))

        // 5. Banner with the app icon (shared icon.png goes one level up)
        save(banner(), to: output.appendingPathComponent("banner.png"))
        if let icon = NSApp.applicationIconImage {
            save(resized(icon, to: 512), to: output.deletingLastPathComponent().appendingPathComponent("icon.png"))
        }

        // 3. Quick-add panel
        let model = QuickAddModel(store: env.store, preferences: env.preferences, translator: env.translator)
        model.prepare(term: "la mariposa")       // detected as Spanish
        model.setAutoTranslation("метелик")
        model.note = "La mariposa vuela entre las flores."
        let quickAdd = capture(QuickAddView(model: model, onClose: {}),
                               size: NSSize(width: QuickAddView.size.width, height: QuickAddView.size.height), transparent: true)
        save(framedPanel(quickAdd), to: output.appendingPathComponent("quick-add.png"))
    }

    // MARK: Capture

    private static func capture<V: View>(_ view: V, size: NSSize, transparent: Bool = false) -> NSBitmapImageRep {
        let window = NSWindow(contentRect: NSRect(x: -20_000, y: -20_000, width: size.width, height: size.height),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = appearance
        window.isOpaque = !transparent
        window.backgroundColor = transparent ? .clear : .windowBackgroundColor
        let host = NSHostingView(rootView: view.environment(env, actions: .none).environment(\.colorScheme, dark ? .dark : .light))
        host.frame = NSRect(origin: .zero, size: size)
        window.contentView = host
        window.orderFrontRegardless()

        // Let SwiftUI lay out, load images and finish its first animations.
        RunLoop.main.run(until: Date().addingTimeInterval(1.2))
        host.layoutSubtreeIfNeeded()
        host.display()

        let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: rep)
        window.orderOut(nil)
        return rep
    }

    // MARK: Composition

    private static let backdrop = [
        NSColor(srgbRed: 0.40, green: 0.40, blue: 1.00, alpha: 1),
        NSColor(srgbRed: 0.60, green: 0.34, blue: 0.96, alpha: 1),
        NSColor(srgbRed: 0.93, green: 0.40, blue: 0.66, alpha: 1),
    ]

    /// Puts a window capture on a gradient backdrop, with rounded corners, traffic lights and a shadow.
    private static func framedWindow(_ shot: NSBitmapImageRep, title: String) -> NSImage {
        let content = NSSize(width: shot.pixelsWide, height: shot.pixelsHigh)
        let scale = CGFloat(shot.pixelsWide) / shot.size.width
        let pad = 70 * scale
        let canvas = NSSize(width: content.width + pad * 2, height: content.height + pad * 2)

        return NSImage(size: canvas, flipped: false) { _ in
            drawBackdrop(in: NSRect(origin: .zero, size: canvas))
            let frame = NSRect(x: pad, y: pad, width: content.width, height: content.height)
            let radius = 12 * scale
            let path = NSBezierPath(roundedRect: frame, xRadius: radius, yRadius: radius)

            NSGraphicsContext.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = NSColor(srgbRed: 0.12, green: 0.05, blue: 0.35, alpha: 0.45)
            shadow.shadowBlurRadius = 40 * scale
            shadow.shadowOffset = NSSize(width: 0, height: -18 * scale)
            shadow.set()
            NSColor.white.setFill()
            path.fill()
            NSGraphicsContext.restoreGraphicsState()

            NSGraphicsContext.saveGraphicsState()
            path.addClip()
            shot.draw(in: frame)
            NSGraphicsContext.restoreGraphicsState()

            // Traffic lights
            let colors = [NSColor(srgbRed: 1, green: 0.37, blue: 0.34, alpha: 1),
                          NSColor(srgbRed: 1, green: 0.74, blue: 0.18, alpha: 1),
                          NSColor(srgbRed: 0.16, green: 0.79, blue: 0.25, alpha: 1)]
            for (i, color) in colors.enumerated() {
                let d = 12 * scale
                let x = frame.minX + (20 + CGFloat(i) * 20) * scale - d / 2
                let y = frame.maxY - 20 * scale - d / 2
                color.setFill()
                NSBezierPath(ovalIn: NSRect(x: x, y: y, width: d, height: d)).fill()
            }

            NSColor.black.withAlphaComponent(0.12).setStroke()
            path.lineWidth = 1 * scale
            path.stroke()
            return true
        }
    }

    /// Puts the floating quick-add panel (already rounded and shadowed) on the backdrop.
    private static func framedPanel(_ shot: NSBitmapImageRep) -> NSImage {
        let content = NSSize(width: shot.pixelsWide, height: shot.pixelsHigh)
        let scale = CGFloat(shot.pixelsWide) / shot.size.width
        // The panel view has transparent room above and below the card — trim it.
        let trimTop = 0 * scale, trimBottom = 110 * scale
        let visible = NSSize(width: content.width, height: content.height - trimTop - trimBottom)
        let pad = 30 * scale
        let canvas = NSSize(width: visible.width + pad * 2, height: visible.height + pad * 2)

        return NSImage(size: canvas, flipped: false) { _ in
            drawBackdrop(in: NSRect(origin: .zero, size: canvas))
            let dest = NSRect(x: pad, y: pad - trimBottom, width: content.width, height: content.height)
            shot.draw(in: dest, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: false, hints: nil)
            return true
        }
    }

    /// README header: icon, name, tagline and feature chips on the gradient backdrop.
    private static func banner() -> NSImage {
        let size = NSSize(width: 1600, height: 560)
        return NSImage(size: size, flipped: false) { rect in
            drawBackdrop(in: rect)

            // App icon with a soft glow
            let iconRect = NSRect(x: 110, y: (size.height - 330) / 2, width: 330, height: 330)
            NSGraphicsContext.saveGraphicsState()
            let glow = NSShadow()
            glow.shadowColor = NSColor(srgbRed: 0.15, green: 0.05, blue: 0.4, alpha: 0.45)
            glow.shadowBlurRadius = 40
            glow.shadowOffset = NSSize(width: 0, height: -14)
            glow.set()
            NSApp.applicationIconImage?.draw(in: iconRect)
            NSGraphicsContext.restoreGraphicsState()

            let textX: CGFloat = 500
            func rounded(_ size: CGFloat, _ weight: NSFont.Weight) -> NSFont {
                let base = NSFont.systemFont(ofSize: size, weight: weight)
                return base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
            }
            let textShadow = NSShadow()
            textShadow.shadowColor = NSColor(srgbRed: 0.15, green: 0.05, blue: 0.4, alpha: 0.35)
            textShadow.shadowBlurRadius = 12
            textShadow.shadowOffset = NSSize(width: 0, height: -4)

            NSAttributedString(string: "Slova", attributes: [
                .font: rounded(132, .heavy), .foregroundColor: NSColor.white, .shadow: textShadow,
            ]).draw(at: NSPoint(x: textX, y: 330))

            NSAttributedString(string: L10n.Docs.tagline, attributes: [
                .font: rounded(38, .semibold), .foregroundColor: NSColor.white.withAlphaComponent(0.95), .shadow: textShadow,
            ]).draw(at: NSPoint(x: textX + 6, y: 270))

            // Feature chips
            let chips = [L10n.Docs.chipAdd, L10n.Docs.chipLanguages, L10n.Docs.chipOffline, L10n.Docs.chipChecklist]
            var x = textX + 6
            var y: CGFloat = 140
            for chip in chips {
                let label = NSAttributedString(string: chip, attributes: [
                    .font: rounded(24, .semibold), .foregroundColor: NSColor.white,
                ])
                let w = label.size().width + 44
                if x + w > size.width - 60 { x = textX + 6; y -= 70 } // wrap onto the next row
                let pill = NSRect(x: x, y: y, width: w, height: 56)
                let path = NSBezierPath(roundedRect: pill, xRadius: 28, yRadius: 28)
                NSColor.white.withAlphaComponent(0.2).setFill()
                path.fill()
                NSColor.white.withAlphaComponent(0.45).setStroke()
                path.lineWidth = 1.5
                path.stroke()
                label.draw(at: NSPoint(x: pill.minX + 22, y: pill.midY - label.size().height / 2))
                x += w + 16
            }
            return true
        }
    }

    private static func resized(_ image: NSImage, to side: CGFloat) -> NSImage {
        NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            image.draw(in: rect)
            return true
        }
    }

    private static func drawBackdrop(in rect: NSRect) {
        NSGradient(colors: backdrop)!.draw(in: rect, angle: -35)
        // Soft light spots for depth
        for (x, y, r, a) in [(0.15, 0.85, 0.55, 0.22), (0.9, 0.15, 0.5, 0.16)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            let center = NSPoint(x: rect.width * x, y: rect.height * y)
            let radius = max(rect.width, rect.height) * r
            NSGradient(colors: [NSColor.white.withAlphaComponent(a), NSColor.white.withAlphaComponent(0)])!
                .draw(fromCenter: center, radius: 0, toCenter: center, radius: radius, options: [])
        }
    }

    private static func save(_ image: NSImage, to url: URL) {
        let size = image.size
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        print("✓ \(url.path)")
    }

    // MARK: Demo data

    private static func writeDemoWords(to url: URL) {
        let day: TimeInterval = 86_400
        let now = Date()
        func word(_ term: String, _ translation: String, _ note: String = "", from source: String = "en",
                  daysAgo: Double, learned: Bool = false) -> Word {
            Word(term: term, translation: translation, note: note, sourceLanguage: source, targetLanguage: "uk",
                 createdAt: now.addingTimeInterval(-daysAgo * day),
                 learned: learned, learnedAt: learned ? now.addingTimeInterval(-daysAgo * day / 2) : nil)
        }
        let words = [
            word("serendipity", "щаслива випадковість", "Finding something good without looking for it.", daysAgo: 0.1),
            word("aprender", "вчити, вивчати", "Quiero aprender algo nuevo cada día.", from: "es", daysAgo: 0.5),
            word("resilient", "стійкий, життєстійкий", daysAgo: 1),
            word("Fernweh", "туга за далекими краями", from: "de", daysAgo: 1.5),
            word("meticulous", "ретельний, скрупульозний", daysAgo: 2),
            word("ubiquitous", "всюдисущий", "Smartphones are ubiquitous.", daysAgo: 3),
            word("eloquent", "красномовний", daysAgo: 5),
            word("la sobremesa", "розмова за столом після їжі", from: "es", daysAgo: 5.5),
            word("wanderlust", "жага до мандрів", daysAgo: 6),
            word("ephemeral", "швидкоплинний", daysAgo: 8, learned: true),
            word("candid", "відвертий", daysAgo: 10, learned: true),
            word("thrive", "процвітати", daysAgo: 12, learned: true),
            word("nuance", "нюанс, відтінок", daysAgo: 14, learned: true),
        ]
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? encoder.encode(words).write(to: url)
    }
}
