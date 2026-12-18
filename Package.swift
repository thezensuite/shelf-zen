// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ShelfZen",
    platforms: [.macOS(.v14)],
    products: [.library(name: "ShelfZenModule", targets: ["ShelfZenModule"])],
    dependencies: [
        .package(url: "https://github.com/thezensuite/zen-kit.git", revision: "ecd4b0d5fe8db76eda55b4eb88c61ca8e301ee9b")
    ],
    targets: [
        .target(name: "ShelfZenCore", path: "Sources/Core"),
        .target(
            name: "ShelfZenModule",
            dependencies: [
                "ShelfZenCore",
                .product(name: "ZenModule", package: "zen-kit"),
                .product(name: "ZenCompatibility", package: "zen-kit"),
                .product(name: "ZenSystem", package: "zen-kit"),
                .product(name: "ZenUI", package: "zen-kit")
            ],
            path: "Sources", exclude: ["Core", "Launcher"], sources: ["App", "Features", "Platform"]
        ),
        .executableTarget(
            name: "ShelfZen",
            dependencies: ["ShelfZenModule", .product(name: "ZenModule", package: "zen-kit")],
            path: "Sources/Launcher",
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(name: "ShelfZenCoreTests", dependencies: ["ShelfZenCore"], path: "Tests/CoreTests"),
        .testTarget(name: "SettingsTests", dependencies: [
            "ShelfZenModule",
            .product(name: "ZenCompatibility", package: "zen-kit"),
            .product(name: "ZenModule", package: "zen-kit"),
            .product(name: "ZenSnapshots", package: "zen-kit"),
            .product(name: "ZenSystem", package: "zen-kit"),
            .product(name: "ZenUI", package: "zen-kit")
        ])
    ]
)
