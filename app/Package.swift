// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MeetingMate",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "MeetingMate", targets: ["MeetingMate"]),
    ],
    targets: [
        .executableTarget(name: "MeetingMate", path: "MeetingMate", exclude: ["MeetingMate.entitlements", "Resources"]),
        .testTarget(name: "MeetingMateTests", dependencies: ["MeetingMate"], path: "MeetingMateTests"),
    ]
)
