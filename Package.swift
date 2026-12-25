// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "exact-mouse-mac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "ExactMouseCore", targets: ["ExactMouseCore"]),
        .executable(name: "ExactMouse", targets: ["ExactMouseApp"])
    ],
    targets: [
        .target(
            name: "CIOHIDBridge",
            path: "Sources/CIOHIDBridge",
            publicHeadersPath: "include",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("CoreFoundation")
            ]
        ),
        .target(
            name: "ExactMouseCore",
            dependencies: ["CIOHIDBridge"],
            path: "Sources/ExactMouseCore",
            linkerSettings: [
                .linkedFramework("ServiceManagement")
            ]
        ),
        .executableTarget(
            name: "ExactMouseApp",
            dependencies: ["ExactMouseCore"],
            path: "Sources/ExactMouseApp",
            linkerSettings: [
                .linkedFramework("Cocoa"),
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "ExactMouseCoreTests",
            dependencies: ["ExactMouseCore"],
            path: "Tests/ExactMouseCoreTests"
        )
    ]
)
