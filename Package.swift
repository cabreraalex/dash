// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "GitHubDash",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "GitHubDash",
            path: "Sources"
        )
    ]
)
