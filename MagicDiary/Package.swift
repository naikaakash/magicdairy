// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "MagicDiary",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(name: "DiaryKit", targets: ["DiaryKit"])
    ],
    targets: [
        .target(
            name: "DiaryKit"
        ),
        .executableTarget(
            name: "MagicDiaryMac",
            dependencies: ["DiaryKit"]
        ),
        .executableTarget(
            name: "MagicDiaryCLI",
            dependencies: ["DiaryKit"]
        ),
        .testTarget(name: "DiaryKitTests", dependencies: ["DiaryKit"])
    ]
)
