# Historical Packaging inventory

Original path: /Users/development/Documents/MeliOra_ThirdParty/MeliOraJitsiSDKPackaging

These directories were not copied into Git. Preserve them in Juan's independent physical backup. Tree SHA-256 is computed from sorted relative paths, entry type, POSIX mode, file size and each file SHA-256 (or symlink target); it is not a tarball SHA.

| Original directory | Entries | Logical file bytes | Tree SHA-256 | Purpose |
|---|---:|---:|---|---|
| `JitsiMeetSDK-device.xcarchive` | 399 | 1081247587 | `4d00bb3a51cca86e0b613d3a510ab0759e7a813fb27c3eb6f44c5a40115fbc92` | historical rollback/provenance |
| `JitsiMeetSDK-NET03B-device.xcarchive` | 399 | 1081247687 | `4589ec0306f297b7fb915f2241f5e6e4d6736c81f367e3976ac5f1ac43478cb1` | historical rollback/provenance |
| `JitsiMeetSDK-UX03B-device.xcarchive` | 399 | 1081253767 | `21332177459c24bc1f7e23399169214b688408581a44de67e6c0a63415fbbb37` | historical rollback/provenance |
| `JitsiMeetSDK-UX03D-device.xcarchive` | 399 | 1081260046 | `13f271f77cbd7016e47fa4a40c5d0c47677709d8023857689b4acaf1c6ea1dea` | historical rollback/provenance |
| `JitsiMeetSDK-UX03D-final-device.xcarchive` | 399 | 1081261361 | `e44666f9c978cd05ce00cf994534d343c908534fee15f4875f807912d093df22` | final UX-03D recovery |
| `JitsiMeetSDK-pre-NET03B.xcframework` | 269 | 45373367 | `c04b2822bea01d59621b2775e018669671016bf7ff773781b51db43600a38ca7` | historical rollback/provenance |
| `JitsiMeetSDK-NET03B.xcframework` | 269 | 45373467 | `d161172e87215fbd427bf60c4c0a5baf4818acd8fa0f50bf14ecf075b9466cd2` | historical rollback/provenance |
| `JitsiMeetSDK-UX03B.xcframework` | 269 | 45391662 | `9e54f3f17c6103382a831c5590bc7f91a4ed46da84411efa79a3d4c2d882f634` | historical rollback/provenance |
| `JitsiMeetSDK-UX03D.xcframework` | 269 | 45393452 | `a2e22188ead99ee23b12a2635c40ca3477048f42a9541f146bc405c3e51aac31` | historical rollback/provenance |
| `JitsiMeetSDK-UX03D-final.xcframework` | 269 | 45393611 | `2a3a3d2f8a9c4007953cf518dedd7b24636dd765fadd5cd4351ff2bbc8d1ae9e` | final UX-03D recovery |

The active LocalPackage artifact is the same tree as JitsiMeetSDK-UX03D-final.xcframework; the historical archives are not required for the three current-version recovery levels. No historical archive was deleted.


## Destination inventory at ARCHIVE-02B

- `jitsi/`: 3,163 copied regular files, approximately 161 MB on disk; source copy checksum dry-run had no differences after documented exclusions.
- `packaging/`: original template, historical README preserved as README_ORIGINAL_2026-11-22.md, revised README, source snapshot, source inventory, SHA references and LocalPackage manifest/docs (no active Artifacts directory).
- `distribution/final/`: JitsiMeetSDK, WebRTC and hermesvm tar.gz. GiphyUISDK not archived pending rights review.
- `dependency_snapshots/`: documentation and placeholder SHA256SUMS only; no tar.gz was created.
- `reference/ios-bfl-host/`: integration documentation only; no BFL vendor binary or APEX application code.
- `docs/`: current recovery procedures, limitations and integrity manifests.

The active LocalPackage JitsiMeetSDK tree matched the UX03D-final tree in a recursive comparison. The three generated tar.gz files passed gzip integrity, archive listing and an extraction-to-isolated-temp comparison of paths, SHA-256 file contents, POSIX modes and symlink targets.

## External resource

The Netlify invitation R2 ZIP remains outside this Jitsi repository; see EXTERNAL_NETLIFY_R2.md. The planned definitive five-part physical backup is described in PHYSICAL_BACKUP_PLAN.md.

Authorized exclusion: `jitsi/tests/prosody/lua/luajwtjitsi_spec.lua` (embedded PEM test fixture). Original laboratory source retained.
