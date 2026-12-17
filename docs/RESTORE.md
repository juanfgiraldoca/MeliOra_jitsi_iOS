# Restoration plan — not yet validated on another Mac

Level 1: obtain the repository including approved Git LFS objects; verify SHA256SUMS and the integrity manifest; extract the four final XCFramework archives into packaging/LocalPackage/Artifacts without stripping directory roots, permissions or symlinks. Giphy remains an external authorization blocker. Open a host project that references Package.swift and validate an iPhone arm64 build.

Level 2: in the same jitsi/ root, extract node_modules.tar.gz and ios_pods.tar.gz (each archive must contain its named top-level directory). Restore both before evaluating their interlinked symlinks. Verify checksums, executable modes and representative symlinks. Do not assume Apple Silicon compatibility. Rebuild only in an isolated copy after inspecting scripts.

Level 3: in a fresh isolated checkout, use the exact lockfiles/toolchain, allow the documented patch-package postinstall, resolve Pods under the pinned lock and compare the resulting dependency tree against Level 2. Rebuild the bundle/device SDK and validate APIs and behavior. A matching bundle or functioning conference alone does not demonstrate an identical native binary.

No level was exercised in ARCHIVE-02B. The original lab, Packaging and MeliOra projects remain the source of truth until a clean-room restore succeeds.

Current status: Level 1 lacks Giphy, Level 2 lacks both snapshots, and Level 3 lacks a tested clean rebuild. No level is autonomous from this GitHub-bound working tree today. The planned physical backup 02 is intended to retain original complete dependencies and original Packaging, subject to authorized handling. See LICENSING_AND_SECURITY.md.

Project status is ARCHIVED / DEVELOPMENT STOPPED. GitHub will preserve source and recovery artifacts, while excluded vendor/dependency components remain in original environments and are planned for a future authorized physical backup. Neither that backup nor a clean rebuild exists yet.

The archived Xcode app project has an empty `DEVELOPMENT_TEAM`; select your own valid team for signed builds. The Prosody JWT Lua test with an embedded PEM fixture is excluded and must be restored only from an authorized upstream source if those tests are needed.

Future physical backup planning: R14 recovery packages, R15-RC1 draft packages, reception prompts, and the original Netlify R2 ZIP are in `/Users/development/Downloads`. Inventory the actual files before packaging; retain R14 and Netlify, replace draft R15-RC1 with finalized R15 MASTER and WORKER packages. Do not copy Downloads wholesale. The physical backup has not yet been created.
