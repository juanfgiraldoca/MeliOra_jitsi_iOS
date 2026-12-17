# BFL host integration reference

The Jitsi SDK does not initialize the BFL hardware. The original MeliOra iOS repository at commit fbdf7601e32f427a749dfa48ee7aff566f449ce5 provides a reference implementation:

- MeliOra/MeliOra/Camera/BFLCameraAdapter.h/.m: sole vendor Camera delegate, bounded main-thread frame delivery and one native Camera.start per process.
- MeliOra/MeliOra/Camera/IntraoralCameraManager.swift: frame state, a revocable video consumer, recent photo snapshot and stale-frame handling.
- MeliOra/MeliOra/Consultation/JitsiTestScreen.swift: prepare BFL, register/revoke consumer, pass UIImage to JitsiMeetView.offerBFLImage, request setBFLVideoEnabled and manage conference lifecycle.
- MeliOra/MeliOra/Consultation/JitsiDebugApplicationDelegate.swift and MeliOraCellularSignalingProxy.swift: Jitsi startup options and optional cellular signaling.
- MeliOra/MeliOra.xcodeproj/project.pbxproj and related Info.plist settings: Swift package path, embedded BFL framework, camera/microphone/local-network descriptions.

The SDK side is jitsi/ios/sdk/src/JitsiMeetView.h/.m and ExternalAPI.h/.m, React Native camera selector, and the WebRTC patch. The host must use its own authorized BFL SDK copy and handle BFL Wi-Fi, image freshness, mute, failure, and cancellation. Do not copy APEX workflows or patient data into a reusable host example.

The BFL_SDK.framework binary was intentionally excluded from this repository. Original locations: MeliOra_iOS/MeliOra/Frameworks/BFL_SDK.framework and laboratory jitsi/ios/app/Frameworks/BFL_SDK.framework. Their binary SHA-256 on the source Mac was 7d87eea177e4921879dc14dba67d4a8ca847f58071033c981a6893477b089374. Obtain an authorized copy from the owner/vendor; do not infer redistribution rights.

The binary reports bundle identifier com.bouffalolab.BFL-SDK, version 1.0 (build 1), arm64. No redistribution license for this specific framework was located. A similarly named open-source Bouffalo SDK is not evidence of rights to this iOS camera binary. Its existing presence in the separate MeliOra_iOS Git repository must be reviewed independently.
