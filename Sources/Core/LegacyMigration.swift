import Foundation

/// The app used to be called "Slovo" (bundle id local.slovo.app). On first launch under the new name,
/// bring the user's dictionary and settings over. The old files are copied, never deleted.
public enum LegacyMigration {
    private static let legacyName = "Slo" + "vo"            // split so project-wide renames don't touch it
    private static let legacyBundleID = "local.slo" + "vo.app"
    private static let doneKey = "migratedLegacyApp"

    /// - Parameters:
    ///   - bundleIdentifier: this app's defaults domain.
    ///   - supportDirectory: the parent of both data folders (Application Support).
    public static func run(defaults: UserDefaults = .standard,
                           bundleIdentifier: String? = Bundle.main.bundleIdentifier,
                           supportDirectory: URL = WordStore.defaultDirectory.deletingLastPathComponent()) {
        guard !defaults.bool(forKey: doneKey) else { return }

        // Dictionary: Application Support/Slovo → …/Slova
        let fm = FileManager.default
        let oldDir = supportDirectory.appendingPathComponent(legacyName, isDirectory: true)
        let newDir = supportDirectory.appendingPathComponent("Slova", isDirectory: true)
        let newFile = newDir.appendingPathComponent("words.json")
        if fm.fileExists(atPath: oldDir.path), !fm.fileExists(atPath: newFile.path) {
            try? fm.createDirectory(at: newDir, withIntermediateDirectories: true)
            for item in (try? fm.contentsOfDirectory(atPath: oldDir.path)) ?? [] {
                try? fm.copyItem(at: oldDir.appendingPathComponent(item), to: newDir.appendingPathComponent(item))
            }
        }

        // Settings: interface language, word languages, onboarding flags…
        // Compare with the app's own domain: `object(forKey:)` also sees global keys such as AppleLanguages.
        let own = defaults.persistentDomain(forName: bundleIdentifier ?? "") ?? [:]
        if let old = defaults.persistentDomain(forName: legacyBundleID) {
            for (key, value) in old where own[key] == nil {
                defaults.set(value, forKey: key)
            }
        }
        defaults.set(true, forKey: doneKey)
    }
}
