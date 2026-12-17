# Licensing and security findings — 2026-12-17

## Prosody fixtures
The four excluded PEM files under jitsi/tests/prosody/fixtures exactly matched Git blob SHA-1 identifiers at public upstream commit f765042bf280cbd7dcd4a9bbdb63b09e9e4d3259. Their source SHA-256 values and Git blob identifiers are recorded here without key content:

| Fixture | Local SHA-256 | Upstream Git blob SHA-1 |
|---|---|---|
| test-asap-private.pem | 47c7a5471f7354b5910f3f9c21c68fda7c5fcd01dd7eb92d1f9404f703afa251 | e7a930b15d9c10ecc3e0ccd014f864f7c98c9257 |
| test-asap-public.pem | f58371446c3b6067795aa2247edf5e89af895061aaf54b799b937777fc85d692 | f8425b2de37034a918ea3fefdc54be0570e76287 |
| test-system-asap-private.pem | 59d28fb2bee8f38eee07bf55de5874524326ac1ca416eafd7852699ef8bee6c7 | a756ba6bb26aeb0e45f1b92b46ec4f9f973b2cee |
| test-system-asap-public.pem | e18fb1037388e6f075defc899330993fb3dd52de9dc15eeb22816fa4ba72560e | 4a9d24dc781c33d5b2ce34fc0a67bb3ac9990d3d |

These are unchanged public test fixtures, not evidence of live credentials. Automatic approval review nevertheless rejected adding private-key payloads to this GitHub-bound repository twice. Do not evade that block. The files remain absent and the affected Prosody tests need an authorized upstream restoration.

## Installed JavaScript dependencies
Eight flagged files in selfsigned 5.5.0, spdy 4.0.2, @jitsi/excalidraw 0.18.7 and two hermes-parser 0.35.0 installations matched their upstream package tarballs byte-for-byte; all downloaded tarballs matched package-lock integrity. selfsigned creates PEM text, spdy has test fixture content, and generated JS contains PEM-like strings. This targeted comparison did not prove that all of node_modules is secret-free.

Of 1,751 installed package roots listed by package-lock, 15 lacked a local package.json license field, and five lacked both that field and a license file: @eloqnt/cli 0.6.19, @eloqnt/format-i18next-json 0.0.5, @eloqnt/sdk 0.6.17, buffers 0.1.1, fuzzy 0.1.3. No redistribution grant for these five was established. A complete node_modules tar was briefly created locally (390,948,105 bytes, gzip integrity passed), then removed from the GitHub-bound destination when the license gap was found. No snapshot is staged or published.

## Giphy native SDK
The active GiphyUISDK 2.2.16 iOS arm64 binary SHA-256 is 842355b27cdc2efb7356c5f0beca5dc085e53e4111bdd397d95b96219793c79b. The full XCFramework original tree SHA-256 is in INTEGRITY_MANIFEST.md. Original: MeliOraJitsiSDKPackaging/LocalPackage/Artifacts/GiphyUISDK.xcframework; the matching lab copy is ios/Pods/Giphy/GiphySDK/GiphyUISDK.xcframework.

The official SDK agreement grants development use and specifies terms for distributing Applications; it restricts providing the SDK itself to third parties except as expressly permitted. It does not establish that storage in a GitHub private repository accessible to future collaborators is authorized for this licensee. Therefore no Giphy archive or full Pods snapshot was prepared for publication. Official acquisition path: GIPHY iOS SDK documentation at https://github.com/Giphy/giphy-ios-sdk and CocoaPods dependency Giphy 2.2.16 as pinned in ios/Podfile.lock. A restored authorized artifact must match the recorded hash/tree before using LocalPackage.
Official agreement: https://support.giphy.com/hc/en-us/articles/360027858552-Giphy-SDK-License-Agreement

## BFL proprietary framework
BFL_SDK.framework declares com.bouffalolab.BFL-SDK, CFBundleShortVersionString 1.0, CFBundleVersion 1 and an iOS arm64 dynamic binary. Binary SHA-256: 7d87eea177e4921879dc14dba67d4a8ca847f58071033c981a6893477b089374. No vendor license or redistribution permission for this particular iOS binary was located. The open-source bouffalo_sdk found online is not evidence that this separate framework is licensed the same way.

Original locations: MeliOra_iOS/MeliOra/Frameworks/BFL_SDK.framework; Jitsi lab ios/app/Frameworks/BFL_SDK.framework; MeliOra_iOS/VendorReference/bfl_test/BFL_SDK.framework. The new Jitsi repository deliberately excludes it. The framework is already tracked in the separate MeliOra_iOS Git repository; that is a distinct licensing question to review with the owner/vendor, not a permission inferred from an earlier commit. Preserve the binary in the authorized physical backup and restore only under confirmed rights.

## Additional precommit finding

`jitsi/tests/prosody/lua/luajwtjitsi_spec.lua` contains one complete private-key PEM block. Its Git blob SHA-1 is `f701192fe1639db8a64841497ad79f2feeb8ee61`, identical to public upstream commit `f765042bf280cbd7dcd4a9bbdb63b09e9e4d3259`. With Master authorization it is excluded in its entirety from this GitHub archive. The original laboratory copy is untouched. Prosody JWT tests requiring this file cannot run from the archived source alone; restoration requires an authorized upstream copy.

The laboratory Xcode project had a local Apple `DEVELOPMENT_TEAM` identifier differing from upstream. Four assignments were neutralized as `DEVELOPMENT_TEAM = "";` only in the archival copy. This does not alter other build settings. A restorer must select a valid Apple development team before signed device builds.

Targeted checks found no additional PEM private-key blocks or high-confidence token patterns in the intended source or three final archives. This is a targeted security review, not a guarantee that every binary is free of sensitive data.
