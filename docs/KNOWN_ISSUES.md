# Known limits and unresolved checks

- Jitsi source has no local Git history; upstream equivalence is unproven.
- The Jitsi XCFramework is device-only (iOS arm64); no simulator slice.
- The lab WebRTC source has the experimental Wi-Fi ICE exclusion macro enabled. This is not a general solution for signaling or media routing.
- BOSH and the cellular proxy require explicit host configuration and compatible server endpoints. The SDK does not launch the proxy.
- Original dependency snapshots are architecture sensitive; at least @swc/core-darwin-x64 is x86_64-only. Apple Silicon restoration has not been validated.
- Reverse-apply of patch-package files succeeded, but additional non-persistent edits to installed dependencies have not been excluded.
- The BFL vendor binary and Giphy native SDK redistribution require rights review before publishing binaries or complete Pods snapshots. Five installed JavaScript packages also lack a local license grant; see LICENSING_AND_SECURITY.md. Giphy's SDK agreement distinguishes application distribution from distributing the SDK itself.
- Private-key PEM fixtures under jitsi/tests/prosody/fixtures were excluded. All four match public upstream Git blobs exactly, but automatic approval review still rejected copying key payloads into this GitHub-bound repository. Prosody tests depending on them will need fixtures restored from an authorized upstream source.
- Packaging's historical README contains pre-build statements that are now obsolete; use the recovery docs here.
- No clean-room rebuild or restoration from another Mac was performed during this archive preparation.


- The Prosody JWT Lua test with an embedded PEM fixture is excluded; signed builds require selecting an Apple development team after restoration.
