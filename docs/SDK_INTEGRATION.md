# Prebuilt SDK integration

Restore distribution/final archives to packaging/LocalPackage/Artifacts with their original XCFramework directory names. Packaging/LocalPackage/Package.swift declares the four binary targets as one MeliOraJitsiSDK product and iOS 16.6 minimum. GiphyUISDK is not present in this repository pending license review; Level 1 is incomplete until an authorized copy is supplied.

The main MeliOra project references ../../../MeliOra_ThirdParty/MeliOraJitsiSDKPackaging/LocalPackage from MeliOra/MeliOra.xcodeproj/project.pbxproj. On another Mac either reproduce the same sibling directory relationship or change the host's local-package reference deliberately. Do not mix the custom SDK and the historical remote JitsiMeetSDK/Giphy packages.

Native API: JitsiMeetView.offerBFLImage: and setBFLVideoEnabled:completion:. The SDK accepts images but owns no BFL hardware or camera start. A host supplies the consumer, lifecycle, permissions and optional signaling proxy.

Giphy 2.2.16 can be resolved through the official GIPHY iOS SDK/CocoaPods channel by an entitled future user. This is a retrieval route, not proof that a newly obtained binary is bit-identical. Compare its iOS arm64 SHA-256 and full tree SHA-256 in INTEGRITY_MANIFEST.md before restoring LocalPackage/Artifacts/GiphyUISDK.xcframework. Do not alter Package.swift to hide the missing target.
