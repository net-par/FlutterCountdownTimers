// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CountdownCore",
    products: [.library(name: "CountdownCore", targets: ["CountdownCore"])],
    targets: [
        .target(name: "CountdownCore", path: "Core"),
        .testTarget(name: "CountdownCoreTests", dependencies: ["CountdownCore"], path: "Tests/Core")
    ]
)
