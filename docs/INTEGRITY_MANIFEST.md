# Integrity manifest — ARCHIVE-02B-COMPLETE, 2026-12-17

Recalculated SHA-256 values for copied files. FILES_SHA256.txt covers 3199 regular files and excludes itself, this document and MANIFEST_SHA256.txt to avoid recursion. No Giphy archive or complete dependency snapshot is present.

| File | Bytes | SHA-256 |
|---|---:|---|
| `jitsi/package-lock.json` | 1476959 | `63308dcccefd58b58c399d4c68980734d4cf992b85a63dadead158757cd3816a` |
| `jitsi/tests/package-lock.json` | 315952 | `19fc3921b05fd78a5c518ffa1c1675018189f9a36f1cf66d27a1fe596c50a9ac` |
| `jitsi/ios/Podfile.lock` | 99304 | `bf4a817a3a84477124fdf2835fd85380accaac655f78b81055096f05dea3e9e9` |
| `jitsi/Gemfile.lock` | 8877 | `5df2fbfad3b182296bd93b67767f0e92f98be082816a63348cfe7162957d4a35` |
| `jitsi/patches/react-native-webrtc+124.0.8.patch` | 72591 | `c756d94536b348d934c447ee91c8f6688686c4fd4e3591b56b95bb5b8a3fab24` |
| `jitsi/patches/@giphy+js-brand+2.2.2.patch` | 4061 | `7cd979d047be9d69a98066732d15406eea3c63246663e6aaa66cfe74fb17f1b5` |
| `packaging/LocalPackage/Package.swift` | 718 | `22b2c62d8a3637a2a81b9f17d5defe445e06de26ca49336d668a2cda62f26c4c` |
| `packaging/source_snapshot.tar.gz` | 457563 | `527acd43212702656185628e7e6edfd08325b56fb9e74cc67f96e72833e1ad07` |
| `distribution/final/JitsiMeetSDK.xcframework.tar.gz` | 13612485 | `b6d6be1f86e8f85b83c83857581f6c34a6c2834e85109a6814847f4f66d8d81d` |
| `distribution/final/WebRTC.xcframework.tar.gz` | 209379425 | `32d2ed2bc0179e3f9b0b46ea6cdfd6d4f25fb2906c45c4616870955739e173b1` |
| `distribution/final/hermesvm.xcframework.tar.gz` | 14369271 | `ef0bb059fb703f242d7ddb1e92ba9af06d8c7046dedd808e0b86c68320232a06` |

## Active original XCFramework tree digests

Tree hashing uses sorted relative paths, entry types, POSIX modes, file sizes, SHA-256 contents and symlink targets. These original artifacts remain outside this destination.

| Artifact | Tree SHA-256 |
|---|---|
| `JitsiMeetSDK.xcframework` | `2a3a3d2f8a9c4007953cf518dedd7b24636dd765fadd5cd4351ff2bbc8d1ae9e` |
| `WebRTC.xcframework` | `34b7f653d5b076853a6c477aa00f8fcf65c0067029119fe00b8b73f3265b43b1` |
| `hermesvm.xcframework` | `58b9d6d30ded794e1e10876243d577bc697e52b7a6e39c76094ae6c8f3d41540` |
| `GiphyUISDK.xcframework` | `1550b0355d64d46ff818cd77a9290a817cb3c492899aea621433ba5737341bc1` |

Active Jitsi main.jsbundle SHA-256: `46c7d5447c1f093fa812bda8c8260f3ee47d167ad9ea992f597d0f03d77e2136`. The three available tar.gz artifacts passed gzip integrity and isolated extraction comparison of file contents, paths, modes and symlinks during ARCHIVE-02B. Giphy and both dependency snapshots remain unverified as archives because they were not created.

External Netlify ZIP (not copied here) SHA-256: `80924d7415305b3c1f2d087958f9783330ac63bb7bd780ade9877f11f1d389a2`. See EXTERNAL_NETLIFY_R2.md.

The Lua test containing an embedded private-key fixture is excluded by authorization. SHA integrity does not imply publication approval. See LICENSING_AND_SECURITY.md.
