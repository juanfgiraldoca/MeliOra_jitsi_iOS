# Source copy exclusions and justification

The jitsi/ copy was checked against the original using rsync --dry-run --checksum with the same filters; no differences were reported. It contains 3,163 regular files. This is a full allowed source snapshot, not a copy of installed dependencies or generated output.

- node_modules/ (~1.1 GB) and ios/Pods/ (~931 MB): installed dependencies. Complete tar snapshots were withheld; see dependency_snapshots/RESTORE_DEPENDENCIES.md.
- ios/build/ (~1.2 MB), android/build/ (~56 KB), xcuserdata, .DS_Store, .xcode.env.local and generated *.jsbundle: regenerated/personal output.
- ios/app/Frameworks/BFL_SDK.framework/ (104 KB): proprietary vendor SDK; original binary SHA-256 7d87eea177e4921879dc14dba67d4a8ca847f58071033c981a6893477b089374. Its reference is documented rather than copied.
- Four tests/prosody/fixtures/*.pem files (two private-key test fixtures and two public counterparts): excluded after automatic approval review rejected copying private-key material into a GitHub-bound repository. Prosody tests using these fixtures are incomplete until restored from an authorized source.
- Local secret/signing filename patterns (*.p8, *.p12, *.key, *.mobileprovision, .env*, GoogleService-Info.plist, dropbox.key): defensive exclusion. No active matching credential file was identified outside the PEM fixtures in the source scan.

No exclusion should be interpreted as proof that all remaining source files or binaries are secret-free. A publication review remains necessary.

The four PEM fixtures were later proven byte-identical to public upstream test fixtures, but a second automatic approval review still rejected copying the private-key payloads. They remain excluded. See LICENSING_AND_SECURITY.md.
