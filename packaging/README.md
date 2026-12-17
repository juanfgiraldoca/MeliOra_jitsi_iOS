# Packaging at ARCHIVE-02B

This copy reflects the already-built UX-03D-final SDK. The original historical preflight README is preserved as README_ORIGINAL_2026-11-22.md and must not be read as current build status.

LocalPackage/Package.swift declares JitsiMeetSDK, WebRTC, hermesvm and GiphyUISDK binary targets under LocalPackage/Artifacts. The source Mac has a JitsiMeetSDK 99.0.0 device-only XCFramework. The active SDK matches JitsiMeetSDK-UX03D-final.xcframework byte-for-byte in the checked tree comparison.

The three approved archives in distribution/final are local recovery candidates. GiphyUISDK was deliberately not archived pending redistribution review. The original Packaging directory and final artifacts remain on the source Mac and must be included in Juan's physical backup. See docs/RESTORE.md and docs/ARCHIVE_INVENTORY.md.
