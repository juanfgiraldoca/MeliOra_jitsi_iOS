// swift-tools-version: 5.9
// Private local, device-only package. No simulator slice for JitsiMeetSDK.
import PackageDescription

let package = Package(
    name: "MeliOraJitsiSDK",
    platforms: [.iOS("16.6")],
    products: [
        .library(name: "MeliOraJitsiSDK", targets: [
            "JitsiMeetSDK", "hermesvm", "WebRTC", "GiphyUISDK"
        ])
    ],
    targets: [
        .binaryTarget(name: "JitsiMeetSDK", path: "Artifacts/JitsiMeetSDK.xcframework"),
        .binaryTarget(name: "hermesvm", path: "Artifacts/hermesvm.xcframework"),
        .binaryTarget(name: "WebRTC", path: "Artifacts/WebRTC.xcframework"),
        .binaryTarget(name: "GiphyUISDK", path: "Artifacts/GiphyUISDK.xcframework")
    ]
)
