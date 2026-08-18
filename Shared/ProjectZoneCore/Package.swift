// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ProjectZoneCore",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "ProjectZoneCore", targets: ["ProjectZoneCore"])
    ],
    targets: [
        .target(
            name: "ProjectZoneCore",
            path: "Sources"
        )
    ]
)

