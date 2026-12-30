# v22.41 — optical blackout and articulated cast research checkpoint

Status: signed side-by-side QA candidate, **not** artistic final or physical-device accepted. Main and prior story saves are unchanged. Candidate package `com.scrapstorm.reforge.blackoutqa`, code 81, distinct debug signer. Existing Vesper is unaffected.

## User-directed differences
- Chapter 6 starts fully black, with HUD and touch input preserved. No visible silhouettes, target indicator or emissive enemy leakage while the lamp is off. Real scene and beam appear with the lamp on. Four scene-only 1280×720 captures: FPP/TPP off each 921,600 black pixels, FPP/TPP on reveal the original opponents. Separate HUD captures demonstrate usable controls. Only Chapter 6 receives the blackout; actual light is computed per fragment on its broad floor/door in Performance mode.
- Original TPP Attack clip lasted one second but the old attack state ended at 0.18s and moved the right hand in the wrong direction. Added a blended upper-body cast layer, restoring animation base each tick, preserving locomotion and smooth camera switching. Actual wrist positions at test peak: Strike right raises, left relaxed; Plasma right `(0.31645, 1.311366, -0.465166)`, left `(-0.313511, 1.277734, -0.453169)` in hero-local space. Right and left support move forward/up. No accumulating rotations in repeated test casts.
- Strike uses a branched, transient electrical ribbon; Plasma uses a concentrated pale hot core, pink envelope, moving circular fronts and distinct contact feedback. Both follow the actual wrist in TPP, not a disconnected origin. Impact damage remains 32 vs 74 (unupgraded). A full accepted nonboss Plasma hit adds bounded stagger/recoil; no extra damage, guard/boss exemptions, authoritative original collision/cover ray retained. FPP Plasma uses existing support animation rather than Strike's single-hand pose.
- Visual fixture uses the actual game and real enemy at a controlled repeatable position. Five framebuffer images from Godot WebGL compatibility (1280×720), including gameplay and inspection camera. Last iteration visibly differentiates forms and raised arms but remains below the requested imposing AAA artistic target. Do not claim final. Prior screenshot iterations are preserved as research evidence.

## Exact final source checks (isolated local user-data directories)
26/26 TPP cast, 11/11 camera, 12/12 transition, 67/67 player reforge, 1251/1251 lens cache, 7/7 hitch witness, 53/53 blackout, 102/102 light, 7/7 build identity, 17/17 adaptive scale, 360/360 power/developer stage: **1913/1913 across 11 gates**. Initial parallel shared-profile run had two failures (save seed and Quality restore), not hidden; independent profiles passed. Native runner now checks real peak palm positions in chapter 9, five independent short performance windows, FPP/TPP off/on screenshots and original save digest. Actual physical test still pending; local WebGL FPS is not device FPS.

APK SHA-256 `80377bc11e7ff654ea875b901e6ec53573ecea95d7dcf80bd385b0c91eb87bca` (both ARM ABIs); matched runner `3163d44cb5d27af170ca8c3403d356226beae2e6c8d8f28249f5ce20cf21bde5`. Both same QA certificate, verified. No private signing credential stored here. APK packaging resource warning from Godot template (themed icon path); install/launch must be checked physically.

## Primary implementation references
- [Epic Lyra layered upper/lower animation](https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine) — adapted separation to original articulated Godot rig.
- [Epic Aim Offset](https://dev.epicgames.com/documentation/unreal-engine/aim-offset-in-unreal-engine?lang=en-US) — bounded aiming pitch on upper body, not copy of engine implementation.
- [Godot AnimationMixer](https://docs.godotengine.org/en/4.4/classes/class_animationmixer.html) — explicit animation advance plus layer restoration.
- [Godot pipeline compilation](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html) — keep hitch attribution and steady windows distinct.

Next: dramatic wrist charge/contact envelopes, stronger motion/stance and screen readability without oversaturating, distinct sound timing, validate on A13 in free Firebase only. Keep rejected art candidates separate; do not rewrite main or call the game done.
