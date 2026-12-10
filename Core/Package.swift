// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PebblePalCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "PebblePalCore", targets: ["PebblePalCore"])],
    targets: [
        .target(name: "PebblePalCore"),
        .testTarget(name: "PebblePalCoreTests", dependencies: ["PebblePalCore"]),
    ]
)
