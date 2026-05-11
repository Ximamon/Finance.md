// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "FinanceMD",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "FinanceMD", targets: ["FinanceMD"]),
        .library(name: "FinanceMDCore", targets: ["FinanceMDCore"])
    ],
    targets: [
        .target(name: "FinanceMDCore"),
        .executableTarget(
            name: "FinanceMD",
            dependencies: ["FinanceMDCore"]
        ),
        .testTarget(
            name: "FinanceMDCoreTests",
            dependencies: ["FinanceMDCore"]
        )
    ]
)
