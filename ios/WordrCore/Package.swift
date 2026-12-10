// swift-tools-version: 6.0
// The Rust library (wordr) as a Swift package for the app. Run
// ios/build-xcframework.sh first: it writes WordrFFI.xcframework and
// Sources/WordrCore/wordr.swift.
import PackageDescription

let package = Package(
    name: "WordrCore",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "WordrCore", targets: ["WordrCore"]),
    ],
    targets: [
        .binaryTarget(name: "wordrFFI", path: "WordrFFI.xcframework"),
        .target(
            name: "WordrCore",
            dependencies: ["wordrFFI"],
            // UniFFI's generated code predates Swift 6's strict checks
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(name: "WordrCoreTests", dependencies: ["WordrCore"]),
    ]
)
