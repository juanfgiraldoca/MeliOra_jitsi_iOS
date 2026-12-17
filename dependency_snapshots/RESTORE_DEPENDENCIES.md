# Complete dependency snapshots — withheld

No node_modules.tar.gz or ios_pods.tar.gz is present in this GitHub-bound repository. Do not call any partial archive a complete original-dependencies snapshot.

node_modules: eight files with PEM-like text match upstream tarballs byte-for-byte and those tarballs match package-lock integrity. They are examples/generated code and a test fixture, not evidence of active credentials. Nevertheless five installed package roots have no license field or local license file: @eloqnt/cli 0.6.19, @eloqnt/format-i18next-json 0.0.5, @eloqnt/sdk 0.6.17, buffers 0.1.1, fuzzy 0.1.3. Their redistribution rights were not established. A complete tar was briefly created locally (390,948,105 bytes), passed gzip integrity, and was removed before any Git operation.

ios/Pods: includes proprietary GiphyUISDK 2.2.16. The official Giphy SDK agreement does not establish permission to distribute the standalone SDK through the private repository. A complete Pods archive was not created.

Alternatives: obtain written rights for the exact SDK/package distribution; have the entitled future user fetch the pinned components from official sources; or preserve the complete original installed dependency trees in the separately planned authorized physical backup 02. A fresh install must be compared against the original tree before claiming equivalence.

When permissions are established, create complete tar archives from the laboratory root without dereferencing symlinks, preserving permissions/executables. Restore node_modules and ios/Pods as siblings under jitsi/ because Pods links into node_modules. Check tar integrity, extract into isolated temp, compare paths/content/modes/link targets, then record SHA-256. Apple Silicon build-host compatibility is not demonstrated.
