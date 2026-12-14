import Foundation

/// The app used to be called "Slovo" (bundle id local.slovo.app). On first launch under the new name,
/// bring the user's dictionary and settings over. The old files are copied, never deleted.
enum LegacyMigration {
    private static let legacyName = "Slo" + "vo"            // split so project-wide renames don't touch it
    private static let legacyBundleID = "local.slo" + "vo.app"

    static func run() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "migratedLegacyApp") else { return }

        // Dictionary: ~/Library/Application Support/Slovo → …/Slova
        let fm = FileManager.default
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let oldDir = support.appendingPathComponent(legacyName, isDirectory: true)
        let newDir = support.appendingPathComponent("Slova", isDirectory: true)
        let newFile = newDir.appendingPathComponent("words.json")
        if fm.fileExists(atPath: oldDir.path), !fm.fileExists(atPath: newFile.path) {
            try? fm.createDirectory(at: newDir, withIntermediateDirectories: true)
            for item in (try? fm.contentsOfDirectory(atPath: oldDir.path)) ?? [] {
                try? fm.copyItem(at: oldDir.appendingPathComponent(item), to: newDir.appendingPathComponent(item))
            }
        }

        // Settings: interface language, word languages, onboarding flags…
        // Compare with the app's own domain: `object(forKey:)` also sees global keys such as AppleLanguages.
        let own = defaults.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "") ?? [:]
        if let old = defaults.persistentDomain(forName: legacyBundleID) {
            for (key, value) in old where own[key] == nil {
                defaults.set(value, forKey: key)
            }
        }
        defaults.set(true, forKey: "migratedLegacyApp")
    }
}
