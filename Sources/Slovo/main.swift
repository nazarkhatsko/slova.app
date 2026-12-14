import AppKit

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory) // runs in the background: no Dock icon
    withExtendedLifetime(delegate) {
        app.run()
    }
}
