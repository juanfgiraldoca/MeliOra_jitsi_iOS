# MeliOra custom Jitsi SDK packaging preflight

This directory is independent of the experimental source tree. No build or package
resolution has been run. `source_snapshot.tar.gz` is a selective recovery copy,
not a buildable checkout; `SOURCE_INVENTORY.tsv` records every included file.

## Verified input versions

- Source release: stable/jitsi-meet_11248 (not proven binary-identical to the
  production JitsiMeetSDK 13.2.0).
- React Native 0.85.2; react-native-webrtc 124.0.8.
- CocoaPods lock: JitsiWebRTC 124.0.2, hermes-engine 0.16.0, Giphy 2.2.16.
- JavaScript Giphy wrapper: @giphy/react-native-sdk 5.0.1.
- Lab Podfile targets iOS 15.1. Keep the MeliOra host target at iOS 16.6.
- Required local toolchain from package.json: Node >=24, npm >=11; CocoaPods,
  installed Pods and patched node_modules are required for the initial archive.

## What belongs in the SDK

- Public JitsiMeetView.h exposes `offerBFLImage:` and
  `setBFLVideoEnabled:completion:` to Objective-C and Swift importers.
- JitsiMeetView.m resolves the active WebRTCModule through the current RCTHost
  moduleRegistry. It does not own the BFL camera.
- WebRTC patch preserves BFL frame injection, camera switching, physical
  frame gate, synthetic regression source and the current ICE Wi-Fi exclusion
  macro (currently set to 1 in WebRTCModule.m).
- React TypeScript changes preserve the conditional preferBosh propagation
  and transport selection in the React bundle packaged by the SDK.

## What stays in the MeliOra host

The BFLLabCameraAdapter, experimental ViewController, proxy and diagnostics
in ios/app are backup references only. Never link BFLLabCameraAdapter or
BFL_SDK.framework into the custom Jitsi framework. Production MeliOra owns
its BFLCameraAdapter and IntraoralCameraManager, camera start/lifecycle,
register/revoke video consumer, future photo/video recording, and a future
cellular signaling proxy. The lab proxy is DEBUG-only, loopback-only, and
currently specific to meet.jit.si. BOSH activation also requires the host to
set the feature flag and preferBosh after proxy readiness; the SDK does not
start the proxy itself.

## Controlled first device archive (instructions only; do not run yet)

1. Keep the lab source and this snapshot unchanged. Inspect
   `patches/react-native-webrtc+124.0.8.patch` before any dependency reinstall.
2. In Xcode open the existing `ios/jitsi-meet.xcworkspace`. Select the
   `JitsiMeetSDK` scheme, Release Archive configuration, and
   `Any iOS Device (arm64)`. Use the locally installed Pods and node_modules.
3. Archive the full `JitsiMeetSDK` target for physical iPhone only. Set
   `SKIP_INSTALL=NO` and `BUILD_LIBRARY_FOR_DISTRIBUTION=YES` for the
   controlled archive. Preserve the archive outside the source tree.
4. Inspect the archived framework's arm64 slice, exported
   `JitsiMeetView.h` selectors, embedded React bundle/resources,
   linked dynamic libraries and minimum OS. Confirm the custom BOSH code
   is in the bundled JavaScript and the WebRTC patch is in the compiled code.
5. Form a device-only `JitsiMeetSDK.xcframework` from that archived
   framework. Use matching local `hermesvm.xcframework` from
   `ios/Pods/hermes-engine/destroot/Library/Frameworks/universal/`,
   `WebRTC.xcframework` from `ios/Pods/JitsiWebRTC/`, and
   `GiphyUISDK.xcframework` from `ios/Pods/Giphy/GiphySDK/`.
   Do not copy the BFL framework into this SDK package.
6. Place those four artifacts under `Artifacts/` beside a reviewed copy of
   `Package.swift.template` renamed to `Package.swift`. The template is
   intentionally inactive until artifact/linkage and redistribution review.
   Add the local package to a separate test host first. Link each dynamic
   framework exactly once; embed and sign for the iPhone. Verify launch,
   ordinary conference/audio/video, then BFL injection and return.
7. Only after the independent host test, plan replacement of production SPM
   Jitsi 13.2.0/Giphy 2.2.12. Never install both SDK variants together.
   Keep a documented rollback to those current versions.

Do not run `ios/scripts/release-sdk.sh`: it removes output, builds both
device and simulator, and writes commits/tags to a separate releases repo.

## Open gates

- The SDK binary and local Swift package have not been built or runtime tested.
- Dynamic framework identities, transitive dependencies, bundle resources,
  signing, and binary redistribution rights must be checked after archive.
- Lab Giphy 2.2.16 differs from production 2.2.12. Do not mix them blindly.
- The lab app project contains a WebRTC file reference to
  `node_modules/react-native-webrtc/ios/WebRTC.xcframework`, which is absent
  locally; the actual Pods JitsiWebRTC artifact exists. Confirm which artifact
  the final archive links before packaging.
- The lab ICE macro is unconditionally enabled in its patched source. Its
  production policy needs explicit review before a release.
- The device-only package cannot be used for a simulator build.
- Package manifest syntax and host compatibility are pending first archive.
