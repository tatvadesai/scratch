// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Scratch",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Scratch",
            path: "Sources/Scratch"
        )
    ]
)
