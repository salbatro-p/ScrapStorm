# v22.10 — local QA acceptance evidence
 
Scope: original ScrapStorm Last Spark, 22 story chapters / 11 environments, seven stored choices. This is a signed experimental QA checkpoint, not a claim of shipping AAA quality or human/physical-phone approval.
 
## Whole campaign, corrected Listener AI
The initial FPP run failed at the final fight, while TPP and Hard passed; the failure logs were retained. Reproduced genuine boss capsule corner stall; after the narrow seek recovery fix, three fresh New Game runs through the actual Main scene completed all 22 chapters via normal movement and abilities:
 
| Route | Chapters | Actual distance | Actions | Final health | Failures |
|---|---:|---:|---:|---:|---:|
| FPP normal | 22/22 | 2,512.353 m | 694 | 73.336 | 0 |
| TPP normal, alternate choices | 22/22 | 2,649.126 m | 767 | 93.0 | 0 |
| FPP Hard | 22/22 | 2,733.552 m | 795 | 66.87856 | 0 |
 
Fixed 60 Hz simulation in Godot headless; elapsed wall times and raw complete results are in evidence. No teleport, HP writes or debug grants in these full campaign routes. All seven decisions are recorded. The isolated corner reproduction separately positions actors to match a recorded failed pose, after actual paired ward release; this is explicitly a diagnostic fixture, not campaign completion.
 
## Evidence boundaries
- Real normal input/physics, save transactions and gameplay state are checked by native Godot scripting, not by human play.
- WebGL render screenshots and measured frame intervals are produced by the actual engine through a local software renderer; they do not establish Samsung FPS.
- Previous exact code49 remains available and preserved; this candidate has not yet completed its own physical Samsung acceptance.
- The scheduled Samsung free-quota tests retain their exact protected artifacts. No paid test or quota-bypass account switching is authorized.
- Historical original 16-chapter v41 expectation is intentionally obsolete and retained separately; its one failure is not concealed.
 
## Current gate index
Final all-current source suite and APK verification counts appended after the exact build. The previous 102-script suite passed before the targeted boss recovery; the final complete rerun is the release checkpoint gate.
 
Known follow-up identified during final review: the verified staged save writer can report an error, but some story transition callers currently ignore that return value. If storage cannot be written (e.g. full storage), the game may temporarily show a transition that is not persisted. Existing old primary/backup handling remains unchanged; a separate successor will explicitly rollback uncommitted progress/reward/decisions and show a retry notice. Do not consider this checkpoint a final release.
 
Final frozen source rerun after real Listener recovery and version identity: **114/114 current scripts returned exit 0 and zero engine errors**. The separately preserved historical v41 16-chapter count fails only its obsolete count, 175/176. Key exact frozen gates: Orison receiver 57/57, guided route 34/34, guardian recovery 47/47, final Main 25/25, real earned checkpoint expedition 26/26, bilingual Orison UI 32,340/32,340, standard UI 15,785/15,785, build identity 6/6, stationary query 4/4, dynamic wave 109/109, HUD parity 1,792/1,792, Frost profile 240/240, telemetry epochs 8/8. Three whole-campaign routes above ran on this same code. No new production change after these gates.
 
APK built from this frozen source: com.scrapstorm.rebuild.qa, code50 / 22.10-runtime-qa, Android API24+, 88,980,946 bytes, 784 archive entries and CRC clean. APK signature verification passed with the same previous QA signer. APK SHA-256: c003838e13eb8331de17f0c14e8deb40fbeee7b4d113e9800aa9c108d09c9690. This attests to the built file, not Samsung runtime acceptance.
