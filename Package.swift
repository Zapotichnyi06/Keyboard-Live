// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KeyboardLiveCore",
    platforms: [.macOS(.v13), .iOS(.v17)],
    products: [.library(name: "KeyboardLiveCore", targets: ["KeyboardLiveCore"])],
    targets: [
        .target(name: "KeyboardLiveCore", path: "Shared"),
        .testTarget(name: "KeyboardLiveCoreTests", dependencies: ["KeyboardLiveCore"], path: "Tests")
    ]
)
