// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Slova",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "Slova",
            path: "Sources/Slova"
        )
    ],
    swiftLanguageModes: [.v5]
)
