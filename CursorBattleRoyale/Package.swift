// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TrashBattleRoyale",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(name: "SharedGameKit", targets: ["SharedGameKit"]),
        .executable(name: "GameServer", targets: ["GameServer"]),
        .executable(name: "macOSApp", targets: ["macOSApp"]),
        .library(name: "iOSApp", targets: ["iOSApp"]),
        .executable(name: "TestRunner", targets: ["TestRunner"])
    ],
    targets: [
        .target(name: "SharedGameKit", path: "SharedGameKit/Sources"),
        .executableTarget(name: "GameServer", dependencies: ["SharedGameKit"], path: "GameServer/Sources"),
        .executableTarget(name: "macOSApp", dependencies: ["SharedGameKit"], path: "macOSApp/Sources"),
        .target(name: "iOSApp", dependencies: ["SharedGameKit"], path: "iOSApp/Sources"),
        .executableTarget(name: "TestRunner", dependencies: ["SharedGameKit"], path: "Tests/TestRunner")
    ]
)
