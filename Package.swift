// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Klick",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Klick", targets: ["Klick"])
    ],
    targets: [
        .executableTarget(
            name: "Klick",
            path: "Sources"
        )
    ]
)
