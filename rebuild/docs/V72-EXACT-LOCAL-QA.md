# v22.32 exact local QA
- 169 independent local gate names; 168 initially passed. Build identity fixture mistakenly still expected code71 instead of code72; corrected fixture and rerun 6/6 with no engine errors. 169/169 successful on correct checks, original failure retained; this was a fixture-only correction before signing.
- Three fresh New Game routes, FPP 22/22 (2530.57m), TPP alternate 22/22 (2590.99m), Hard 22/22 (2691.18m), no teleport, direct HP writes or debug grants. Chapter results matched the v22.30 comparison.
- Two earned completed-save epilogues: 229/229 each, 65/65 trace pages each; 3343/3343 synthesis UI, 8768/8768 trace UI (unchanged).
- 19,545/19,545 focused archive checks (180 screens + actual touch and resize) and independent 103,786/103,786 across 948 all-category screens. 24 actual WebGL captures; zero errors in accepted fixture renders; initial failed fixture export preserved separately.
- Signed APK 89,974,168 bytes SHA-256 ac4da5a3669d7774d2b92a95ef1934cac303698d361789ac23481c3984d10a26, code72 package com.scrapstorm.rebuild.qa, API24. No new physical-device test; existing A13 physical proof applies to code62 only.
