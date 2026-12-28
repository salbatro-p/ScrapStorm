# ScrapStorm v22.15 / code 55 — exact local QA

## Final source and route verification
Final static-plaque revision: 137/137 native test invocations exit zero with no reported engine errors. The original older 16-chapter gate is intentionally retained and separately labeled obsolete; the final 22-chapter count gate is current. Native world sign localization 1,092/1,092 (112 static signs, 91 translated, 21 preserved), Meridian dome/signal flow 28/28, Meridian geometry resource 3,753/3,753, Meridian physical structure signature unchanged from code54 (56 colliders).
Three complete unseeded controller-level routes used actual movement and ordinary HUD actions:
| Route | Chapters | Distance (m) | Actions | Final HP | Decisions |
|---|---:|---:|---:|---:|---:|
| FPP Normal | 22/22 | 2,537.597 | 701 | 78.0 | 7 |
| TPP Normal alternate | 22/22 | 2,602.697 | 768 | 93.0 | 7 |
| FPP Hard | 22/22 | 2,674.178 | 778 | 44.2564 | 7 |
One initial FPP run failed during the chapter14 encounter; logs retained. Rerun of final visual revision succeeded; this demonstrates actual route completion, not that a visual sign relocation caused the change or that every run is guaranteed. No teleport, health writes or free currency in the full controller-level test.
Final six close sign renders and eight liveflow renders were visually inspected in actual Godot WebGL; fixture evidence not physical Android screenshots. A preliminary test accidentally loaded a different diagnostic scene; failure retained and uniquely named final rerun produced 6/6 matched frames with no browser or engine errors.

## Acceptance boundary
This is a signed side-by-side QA candidate, not final production or proof of AAA quality. Physical Android performance, device compatibility, sustained GPU/frame times, and human progression are not accepted by these tests. Free physical quota is reserved for the separately identified older code33 and only verified free tests will be used. Original user saves and official main remain untouched.

## Exact installable artifact
ScrapStorm-LastSpark-v22.15-QA.apk, 89,680,188 bytes, SHA-256 49047d7d0d836efeafea8f7ad721bc9160c4636df7b44b3884e7b721e0c72fa3. Android min API24, package com.scrapstorm.rebuild.qa, code55; same QA signing certificate as earlier candidates (SHA-256 6b2e346eea8065a484b12a59c4e049b8d81fe02c571caf504b784acf59154db8). 812 ZIP entries CRC clean; signature verified. Actual physical installation of this exact build is not yet validated.
