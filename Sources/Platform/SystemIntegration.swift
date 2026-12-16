import AppKit
import Observation
import ServiceManagement
import Core

/// Launch at login (SMAppService).
@MainActor
public enum LoginItem {
    public static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    public static func setEnabled(_ enabled: Bool) throws {
        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }
}

extension Appearance {
    /// nil follows the system.
    public var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

/// The interface languages that ship with the app, and the per-app override (`AppleLanguages`).
@MainActor
@Observable
public final class InterfaceLanguage {
    /// Interface languages in the bundle (one per .lproj folder).
    public let available: [String]
    /// The override chosen when the app launched; nil follows the system.
    public let launchedWith: String?
    /// The override chosen now (takes effect after a relaunch).
    public private(set) var override: String?

    @ObservationIgnored private let bundle: Bundle
    @ObservationIgnored private let defaults: UserDefaults

    /// - Parameter domain: the defaults domain holding the override (the app's own; a scratch one for screenshots).
    public init(bundle: Bundle = .main, defaults: UserDefaults = .standard, domain: String? = Bundle.main.bundleIdentifier) {
        self.bundle = bundle
        self.defaults = defaults
        // `localizations` can list a language twice (Info.plist + .lproj folders).
        available = Array(Set(bundle.localizations).subtracting(["Base"])).sorted()
        // Read the app's own domain: `stringArray(forKey:)` would also see the global AppleLanguages.
        let current = (domain.flatMap(defaults.persistentDomain(forName:))?["AppleLanguages"] as? [String])?.first
        launchedWith = current
        override = current
    }

    /// The language the system would pick for the interface (ignoring the override).
    public var systemLanguage: String {
        let system = UserDefaults(suiteName: UserDefaults.globalDomain)?.stringArray(forKey: "AppleLanguages") ?? []
        return Bundle.preferredLocalizations(from: available, forPreferences: system).first ?? "en"
    }

    /// Whether a relaunch is needed to apply the chosen language.
    public var needsRelaunch: Bool { override != launchedWith }

    public func set(_ code: String?) {
        override = code
        if let code { defaults.set([code], forKey: "AppleLanguages") } else { defaults.removeObject(forKey: "AppleLanguages") }
    }

    /// Relaunches the app so a new interface language takes effect.
    public func relaunch() {
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: "/bin/sh")
        relaunch.arguments = ["-c", "sleep 0.6; /usr/bin/open \"$0\"", bundle.bundlePath]
        try? relaunch.run()
        NSApp.terminate(nil)
    }
}
