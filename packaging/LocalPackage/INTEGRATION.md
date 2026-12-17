# Private local Jitsi SDK package — integration plan only

This package has not been added to MeliOra and has not been built in a host.
It is device-only because JitsiMeetSDK.xcframework has only an iOS arm64 slice.
Do not distribute as a production release.

## Provenance

- JitsiMeetSDK: built once from stable/jitsi-meet_11248, Release iPhone
  archive at `../JitsiMeetSDK-device.xcarchive`. Its CFBundleShortVersionString
  is 99.0.0, not the production SDK's 13.2.0.
- React Native 0.85.2; react-native-webrtc 124.0.8.
- Hermes: Podfile.lock hermes-engine 0.16.0; copied unchanged from
  `ios/Pods/hermes-engine/destroot/Library/Frameworks/universal/hermesvm.xcframework`.
- WebRTC: Podfile.lock JitsiWebRTC 124.0.2; copied unchanged from
  `ios/Pods/JitsiWebRTC/WebRTC.xcframework`.
- Giphy: Podfile.lock Giphy 2.2.16, with @giphy/react-native-sdk 5.0.1;
  copied unchanged from `ios/Pods/Giphy/GiphySDK/GiphyUISDK.xcframework`.
- Original selective source inventory: `../SOURCE_INVENTORY.tsv`,
  SHA-256 `b860226ae39ad2b85cedb6849abad797fc901853f5a8b174cc3156fce8732436`.

The four binary targets are declared in Package.swift and offered through the
MeliOraJitsiSDK library product. The app continues to import the JitsiMeetSDK
module. No additional SPM remote package is declared by this local package.

## Later, only after approval: replacement in MeliOra

1. Record the current project and Package.resolved state for rollback. The
   current graph resolves remote Jitsi 13.2.0, Giphy 2.2.12, WebRTC 124.0.2,
   and libwebp-xcode 1.6.0. Do not keep those remote Jitsi/Giphy binaries
   alongside this local package.
2. In Xcode remove the remote JitsiMeetSDK product/package and the explicit
   giphy-ios-sdk 2.2.12 package/product. Review the resulting graph to ensure
   old WebRTC, Hermes, Giphy and libwebp products are not still linked or
   embedded. Keep the unrelated BFL_SDK.framework integration unchanged.
3. Add this directory as a local Swift package and attach its
   MeliOraJitsiSDK library product to the MeliOra app target. Confirm that
   JitsiMeetSDK, hermesvm, WebRTC and GiphyUISDK each link and embed exactly
   once and are signed by the host during an iPhone build.
4. First validate ordinary Jitsi launch and bidirectional audio/video on a
   physical iPhone. Then connect IntraoralCameraManager's revocable frame
   consumer to JitsiMeetView.offerBFLImage: and use
   setBFLVideoEnabled:completion: only in a separately approved milestone.
5. The host must own BFL capture and the cellular proxy. The SDK contains
   the conditional BOSH code, but the experimental proxy and its Debug-only
   activation in ios/app/src/AppDelegate.swift are not in this package.
   The ICE Wi-Fi-exclusion macro is fixed to 1 in this binary. Review both
   policies before production use and verify provider behavior beyond
   meet.jit.si.

## Rollback after a future integration

Remove the local package product and reference from MeliOra. Restore the
previous remote JitsiMeetSDK exact 13.2.0 and explicit Giphy exact 2.2.12
requirements and their resolved graph, including WebRTC 124.0.2 and
libwebp-xcode 1.6.0 as needed. Confirm one instance of each dynamic
framework and verify the pre-integration Jitsi and BFL paths on iPhone.
This document does not perform any of those changes.

## Remaining gates

- The local package manifest and binary set are structurally prepared but
  have not been resolved or linked by Xcode. Runtime symbol compatibility
  and signing remain unverified.
- Giphy 2.2.16 differs from production's 2.2.12; never mix versions.
- Confirm private redistribution terms for third-party binaries before
  sharing this package outside the authorized team.
- Simulator builds are unavailable until a matching Jitsi simulator slice
  is produced in a separate approved build.
- BOSH/Cellular proxy and unconditional ICE setting remain experimental.
