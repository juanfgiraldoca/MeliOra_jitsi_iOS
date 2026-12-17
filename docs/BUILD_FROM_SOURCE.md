# Rebuild routes and limits

The source and exact lockfiles are in jitsi/. Patches must remain at jitsi/patches/ because package.json postinstall calls patch-package. The current installed dependency tree is not proven equivalent to a fresh install plus these patches. Do not run a fresh install over the archived laboratory.

Historical packaging procedure is described by packaging/README_ORIGINAL_2026-11-22.md and the lab iOS scripts/workspace. Its pre-build status statements are stale. A controlled device archive used the JitsiMeetSDK scheme, Release, generic iOS device, SKIP_INSTALL=NO, BUILD_LIBRARY_FOR_DISTRIBUTION=YES and CODE_SIGNING_ALLOWED=NO. This is an observation from prior project records, not a rebuild performed here.

Do not run jitsi/ios/scripts/release-sdk.sh or release-sdk-lite.sh as a recovery shortcut: they clean outputs and perform Git commit/tag operations. Validate every script before use. A clean isolated installation should use the recorded Node/npm/CocoaPods toolchain and lockfiles, then verify patch application and dependency equivalence before any archive. Bundle and binary bit-for-bit reproducibility is unproven.
