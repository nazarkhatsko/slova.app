// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Slovo",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "Slovo",
            path: "Sources/Slovo"
        )
    ],
    swiftLanguageModes: [.v5]
)
