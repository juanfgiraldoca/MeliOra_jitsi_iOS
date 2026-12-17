# Netlify invitation R2 — external MeliOra resource

The original ZIP is NOT part of this Jitsi repository. Location on source Mac: /Users/development/Downloads/MeliOra_Invitacion_Multidispositivo_R2.zip. Size 43,957 bytes. ZIP SHA-256: 80924d7415305b3c1f2d087958f9783330ac63bb7bd780ade9877f11f1d389a2. ZIP CRC verification passed for all members:

| Member | Uncompressed bytes | CRC32 | SHA-256 |
|---|---:|---|---|
| index.html | 5,103 | 1431ee76 | 55e7b1be36e6ce8301571da4455954fc2801736687a0715f1cb174ae4ab1c968 |
| meliora_logo.png | 44,670 | ca954e45 | 3eb17ac476e3e5b40ce866adc4e1cc1038fb3b8e7e427a54a99dc567afc3ff94 |
| LEEME.txt | 4,065 | 4ae37c6c | 78dc78ac2341fb1ce89c5ffb3c467d9cf625cc737c7887a33ec26feb46eba176 |

The page fixes a fictitious room and server https://meet.ffmuc.net in its own script. It does not take destination parameters from the page query. The native invitation carries only server and room. On iPhone/iPad it offers an explicit meliora://conference tap; Chrome Android uses an intent://conference URL with package com.meliora.app, other Android browsers use meliora://conference. Desktop uses the HTTPS Jitsi room; a manual native alternative is retained for unusual mobile identification. No timer, automatic redirect or hidden iframe was found. There are no external scripts or stylesheets; the logo is bundled. The page still depends on Netlify hosting, browser support for the custom scheme, the installed native app and meet.ffmuc.net.

LEEME.txt documents local simulated routing checks (16/16), not a physical R2 test, and says the ZIP was not yet published when prepared on 2026-12-11. Juan later confirmed using this ZIP for Netlify publication. Current deployed content was not compared with the ZIP. Original publication instructions: extract index.html and meliora_logo.png together into the authorized site's root; retain the prior deploy for rollback. Do not publish from this archive task.

Future recovery mapping:
- MASTER ZIP01: context/architecture; ZIP02: original ZIP/evidence; ZIP03: documented decision history when available.
- WORKER ZIP01: architecture; ZIP02: iOS deep-link contract; ZIP05: original ZIP/restoration.
- Physical backup 05_Project_Resources_and_Recovery.tar.gz: NETLIFY folder with original ZIP and deployment/recovery documentation.
No MASTER, WORKER or physical backup archives were created here.

The original LEEME identifies the existing Netlify site as https://glittering-dodol-407704.netlify.app/. This URL is a deployment reference only; current deployed bytes were not inspected.
