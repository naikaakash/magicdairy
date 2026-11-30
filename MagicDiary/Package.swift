// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "MagicDiary",
    platforms: [
        .macOS(.v13)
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
        )
    ]
)
