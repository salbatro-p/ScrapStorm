# v22.11 (code 51) — exact local acceptance evidence

Frozen candidate replaces no previous APK or save. Full native regression: 124 distinct successful invocations (including two final-fight configurations). The previous downed fixture failed 4/6 because it called restart but never wrote a valid checkpoint before asking the now fail-safe Continue logic to load. The original failure is retained; the fixture now creates a real starting save, and passed 7/7. A separate newly added corrupt-down checkpoint gate passed 9/9, verifying that a death/retry cannot replace unreadable files and recovery uses a validated backup. No production code was changed to make that old fixture pass. The historical original v41 gate is separately retained and its obsolete 16-chapter count expectation is not counted.

## Complete campaign (native Godot, normal game controls, no teleport)
| Route | Chapters | Distance (m) | Actions | End fight health | Seven story decisions | Failures |
|---|---:|---:|---:|---:|---|---|
| FPP | 22/22 | 2533.802 | 715 | 54.68 | saved | none |
| TPP alternate choices | 22/22 | 2610.135 | 761 | 88.336 | saved | none |
| Hard | 22/22 | 2739.195 | 808 | 44.2564 | saved | none |

This is automated gameplay, not proof of human enjoyment or physical-phone performance. Fault-injection and visual fixtures are separate from complete routes. The app-level save writer uses verified temporary files and rename, not an assurance of native fsync/power-loss durability. The actual user's files were not modified. This version is a local QA candidate pending free physical Android acceptance. Code33 and code49 previously scheduled Android tests remain separate, unchanged.

## Scope
- Transaction core 234/234, filesystem edges 40/40, actual Main write failure/retry 46/46, corrupt-load recovery 15/15, downed corrupt-load recovery 9/9.
- Original choice-specific epilogue: engine geometry/camera 3406/3406; normal and reduced-motion paths 34/34 each with actual final encounter and save failure; caption/error layouts 500/500; original nonmusical cues measured 22/22 PCM checks.
- Actual WebGL visual art fixtures 24/24 per A/B revision; A rejected for framing; final B inspected. The fixture is not an end-to-end campaign.
- All final passing regression invocations reported zero engine errors by the captured checks. APK minimum Android API 24. Signature checked separately.

Signed APK SHA-256: `1502d96688ac166fe05aa6073102f5a8ae796a712a7e0eff8ec00758b6c3049a`. Size 89,338,194 bytes, 793 ZIP entries verified, CRC clean. Package com.scrapstorm.rebuild.qa, code51, version 22.11-story-qa, min API24. Same prior QA signature verified. 
