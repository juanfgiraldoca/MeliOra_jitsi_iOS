# Observed build environment, 2026-12-16

Source Mac: Intel x86_64; Xcode 26.3 (17C529); Apple Swift 6.2.4; Node 24.14.0; npm 11.9.0. package.json requires Node >=24 and npm >=11; .nvmrc says 24. Podfile.lock records CocoaPods 1.16.2, but pod was not available on PATH during the audit. Lockfiles: jitsi/package-lock.json (lockfileVersion 2), jitsi/tests/package-lock.json, jitsi/ios/Podfile.lock and jitsi/Gemfile.lock.

Observed versions: React Native 0.85.2; react-native-webrtc 124.0.8; JitsiWebRTC Pod 124.0.2; hermes-engine 0.16.0; Giphy 2.2.16; JitsiMeetSDK 99.0.0. The customized Jitsi XCFramework has only an iOS arm64 device slice. Apple Silicon build-host compatibility has not been demonstrated. At least @swc/core-darwin-x64 in the installed node_modules is x86_64-only.

Build signing identity, provisioning profiles and any credentials are not stored here. The current MeliOra host target uses iOS 16.6 and references the local Swift package by a sibling relative path; future standalone hosts need their own reviewed path/configuration.

Git LFS 3.8.1 (darwin amd64) is now installed at /usr/local/bin/git-lfs and configured locally in the destination repository. This does not confirm GitHub account storage or bandwidth allowance.
