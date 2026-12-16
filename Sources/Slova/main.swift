import AppKit

MainActor.assumeIsolated {
    let args = CommandLine.arguments
    if let i = args.firstIndex(of: "--render-docs") {
        // Developer mode: render README screenshots (see scripts/screenshots.sh).
        let path = args.indices.contains(i + 1) ? args[i + 1] : "docs/images"
        DocsRenderer.dark = args.contains("--dark")
        DocsRenderer.run(output: URL(fileURLWithPath: path))
    }

    LegacyMigration.run() // dictionary and settings from the app's old name, "Slovo"

    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory) // runs in the background: no Dock icon
    withExtendedLifetime(delegate) {
        app.run()
    }
}
