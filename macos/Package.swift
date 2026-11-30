// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "OBSRecording",
    platforms: [.macOS("27.0")],
    products: [.executable(name: "OBSRecording", targets: ["OBSRecording"])],
    targets: [
        .executableTarget(name: "OBSRecording"),
        .testTarget(name: "OBSRecordingTests", dependencies: ["OBSRecording"])
    ]
)
