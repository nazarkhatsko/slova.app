// swift-tools-version:6.0
import PackageDescription

// Layers (each depends only on the ones above it):
//
//   Core             model, storage, preferences, language logic — Foundation only, unit-tested
//   Platform         macOS integrations: translation, speech, selection, hotkeys, login item
//   UI               design system, strings, environment values — SwiftUI, no app state
//   Features/*       one module per screen: QuickAdd, Dictionary, Quiz, Settings
//   Slova            the app: composition root, windows, menus, services
let package = Package(
    name: "Slova",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "Slova", targets: ["Slova"]),
    ],
    targets: [
        .target(name: "Core"),
        .target(name: "Platform", dependencies: ["Core"]),
        .target(name: "UI", dependencies: ["Core"]),
        .target(name: "QuickAddFeature", dependencies: ["Core", "Platform", "UI"], path: "Sources/Features/QuickAdd"),
        .target(name: "DictionaryFeature", dependencies: ["Core", "Platform", "UI"], path: "Sources/Features/Dictionary"),
        .target(name: "QuizFeature", dependencies: ["Core", "UI"], path: "Sources/Features/Quiz"),
        .target(name: "SettingsFeature", dependencies: ["Core", "Platform", "UI"], path: "Sources/Features/Settings"),
        .executableTarget(
            name: "Slova",
            dependencies: ["Core", "Platform", "UI", "QuickAddFeature", "DictionaryFeature", "QuizFeature", "SettingsFeature"]
        ),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
    ],
    swiftLanguageModes: [.v5]
)
