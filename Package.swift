// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DeskBuddy",
    platforms: [.macOS(.v12)],
    products: [.executable(name: "DeskBuddy", targets: ["DeskBuddy"])],
    targets: [
        // Pure Swift logic: no AppKit, fully unit-testable.
        .target(name: "DeskBuddyCore"),
        // The macOS app: AppKit + SpriteKit.
        .executableTarget(name: "DeskBuddy", dependencies: ["DeskBuddyCore"]),
        .testTarget(name: "DeskBuddyCoreTests", dependencies: ["DeskBuddyCore"]),
    ]
)
