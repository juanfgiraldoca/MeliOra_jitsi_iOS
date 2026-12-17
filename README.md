# MeliOra custom Jitsi iOS recovery snapshot

**Project status: ARCHIVED / DEVELOPMENT STOPPED.** GitHub scope is customized source, three verified prebuilt artifacts, metadata and recovery documentation. Standalone recovery is not fully self-contained; the physical backup is planned but has not been generated. No clean rebuild has been validated.

Archived laboratory source for a customized JitsiMeetSDK 99.0.0 with BFL frame injection, unified camera selection, BOSH signaling support and experimental cellular ICE configuration. This is an archive, not a supported production release.

## Recovery levels

1. **Prebuilt SDK:** restore four XCFrameworks into `packaging/LocalPackage/Artifacts/` and use `packaging/LocalPackage/Package.swift`. The Jitsi XCFramework has an iOS arm64 device slice only.
2. **Original installed dependencies:** planned, but both complete snapshots are withheld pending licensing/security decisions. Restore both in the same `jitsi/` root when authorized; this level has not been tested on a clean Mac.
3. **Fresh dependency installation:** use the lockfiles and patches in `jitsi/` with a compatible toolchain. A clean reconstruction has not been verified.

See `docs/RESTORE.md`, `docs/ARCHIVE_INVENTORY.md`, and `docs/KNOWN_ISSUES.md` before using this repository. Git LFS 3.8.1 is now installed and configured locally; archive patterns and the pre-push hook are present. Do not commit or push until the private-account quota, licensing decisions and the missing recovery components are reviewed.

The proprietary BFL framework is intentionally absent. A host application must own BFL capture and pass UIImages to Jitsi; see `docs/BFL_INTEGRATION.md`. No patient data or APEX application logic is part of the Jitsi integration reference.


## Current completeness (2026-12-17)

| Level | Material present here | Status |
|---|---|---|
| 1, prebuilt | JitsiMeetSDK, WebRTC and Hermes archives | Incomplete: GiphyUISDK excluded pending rights review; no clean host restore |
| 2, installed dependencies | No complete node_modules or Pods snapshots | Blocked by five unresolved JavaScript package licenses and Giphy redistribution; future authorized physical backup planned |
| 3, fresh installation | Source, lockfiles and persistent patches | Source preserved with four PEM fixtures excluded; clean rebuild and upstream-tree equivalence unverified |

Do not commit or push yet. See docs/LICENSING_AND_SECURITY.md for the exact blockers, docs/EXTERNAL_NETLIFY_R2.md for the invitation ZIP kept outside this repository, and docs/PHYSICAL_BACKUP_PLAN.md for the future independent backup.

## Precommit security hold

The upstream Prosody Lua test containing an embedded private-key PEM fixture is deliberately excluded from this GitHub archive. Its original remains in the laboratory; see docs/LICENSING_AND_SECURITY.md.
