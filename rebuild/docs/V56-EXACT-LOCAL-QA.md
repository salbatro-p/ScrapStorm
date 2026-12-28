# v22.16 / code56 exact local QA

Final source based on verified v22.15 with collision-aware enemy fallback, no prior source overwritten. Broad suite 141/142 initial invocations, one stale build-identity fixture still searched literal 22.15 instead of new 22.16 (the actual project and package checks were already correct). Corrected only that fixture assertion and reran 6/6, giving all 142 distinct invocation gates passing against the final production source. Retained original failure; no failed production assertion hidden. New actual physics gates: 168/168 (42 fixtures), 16/16 wide-body repeats, 9/9 safety, 4/4 support, 4/4 crowd budget. Existing enemy154/154, integration125/125, boss41/41, pause23/23, Gyrekeeper31/31 using the earned Cinder bridge checkpoint.
Three independent full route runs from New Game across 22 chapters:
| Route | Distance m | Actions | Final HP |
|--|--:|--:|--:|
| FPP Normal | 2529.220 | 702 | 54.68 |
| TPP Alternate | 2613.664 | 767 | 88.336 |
| FPP Hard | 2703.078 | 788 | 67.528 |
All seven story choices persist. No teleport, health writes or free currency. Actual Godot WebGL matched top-down fixture & oblique view demonstrate new agent walking around wall (LOS clear at 4s, damage only after clear LOS). These are diagnostic scenes; neither phone performance nor human skill/challenge is certified.
APK: ScrapStorm-LastSpark-v22.16-QA.apk, 89,680,188 bytes, code56, Android minimum API24, package com.scrapstorm.rebuild.qa, SHA-256 3837326f40f9bc3f8e3a14fe534aec9784639c0465a2f88174d2cde91d753cae. Same QA signature, 812 ZIP entries CRC clean. Real Samsung acceptance still pending and scheduled tests target independently named older candidates, not this exact build.
