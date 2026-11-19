// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "agentic",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .executable(name: "Agentic", targets: ["AgenticApp"]),
        .executable(name: "agentic-task", targets: ["AgenticTaskCLI"]),
        .library(name: "AgenticCore", targets: ["AgenticCore"])
    ],
    dependencies: [
        .package(
            url: "https://github.com/nodes-app/swift-markdown-engine",
            revision: "ca0d9798b0e18a590840b366295f5a686c9c3daf"
        )
    ],
    targets: [
        .target(
            name: "AgenticCore"
        ),
        .executableTarget(
            name: "AgenticApp",
            dependencies: [
                "AgenticCore",
                .product(name: "MarkdownEngine", package: "swift-markdown-engine")
            ]
        ),
        .executableTarget(
            name: "AgenticFoundationRunner",
            dependencies: ["AgenticCore"]
        ),
        .executableTarget(
            name: "AgenticTaskCLI",
            dependencies: ["AgenticCore"]
        )
    ]
)
