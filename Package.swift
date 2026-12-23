// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Flank",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "FlankCore",
            targets: ["FlankCore"]
        ),
        .executable(
            name: "Flank",
            targets: ["Flank"]
        )
    ],
    targets: [
        .target(
            name: "FlankCore",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .executableTarget(
            name: "Flank",
            dependencies: ["FlankCore"],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "FlankCoreTests",
            dependencies: ["FlankCore"],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
