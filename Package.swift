// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GuitarCoach",
    platforms: [.macOS(.v14)],
    targets: [
        // Musik- und Erkennungslogik ohne Oberfläche und ohne Mikrofon, dadurch testbar.
        .target(name: "GuitarCore"),
        .executableTarget(name: "GuitarCoach", dependencies: ["GuitarCore"]),
        .testTarget(name: "GuitarCoreTests", dependencies: ["GuitarCore"]),
    ],
    swiftLanguageModes: [.v5]
)
