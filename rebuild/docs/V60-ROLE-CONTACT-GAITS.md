# v22.20 — distinct contact-aware locomotion for four roles

Rust (heavy armored march), Captain (deliberate command stride), Silence (low-lift stalking), Zero (asymmetric corrupted gait) get independent original forward-contact clips. Erased's previous fast gait retained. Existing Walk retained for slowly moving and strafing; runtime selects role-specific contact motion only when aligned with actual travel. Each clip uses the role's actual rigid-link dimensions, ground-contact stroke, timing, swing lift, torso lean and visual root height. A conservative smooth maximum of required hip heights keeps both legs within reach and avoids the previous constant squat. Meshes, source geometry and all original clip keyframes remain byte-matched across all 12 near/mobile/LOD GLBs. Neutral root/foot resets were added for transition integrity only.
The adaptation is inspired by [Epic two-bone IK](https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-blueprint-two-bone-ik-in-unreal-engine) and [Lyra animation](https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine). No copied characters, animations or original music.

## Art and import validation
A fixed pelvis drop A looked too squat in 16 matched Godot rendered poses. Rejected and authored variable-height B; all 16 actual matched poses inspected. The 30fps import initially caused Rust contact error25.8mm and excessive stroke rate error; rejected. Only changed 12 GLBs are imported at 60fps, preserving original authored sample precision. Final 60/60 actual gait gate: planted height maximum error 1.203mm, stroke speed max error0.007982m/s, variant max error1.193e-7m, original root restored on Attack/Idle. Independent original clip check 24/24: 2600 named node-pose samples, max positional deviation1.362mm, angle0.003239rad, all original clip lengths identical. Imported .scn files together increased about161KB; this is a local storage delta, not phone FPS.

## Real physics and foot-motion comparison
Each role had identical 90 sampled body trajectories, state/yaw, health and damage (360/360) versus stable scheduling baseline. All three full 22-chapter controller-level routes now have exactly identical chapter records, actions, distance and final health vs v22.19; the visual-only intent is supported.
| Role | Original median slip m/s | Contact gait median m/s | Samples A/B |
|---|---:|---:|---:|
| Rust | 2.200 | .00227 | 337/456 |
| Captain | 2.200 | .07670 | 138/164 |
| Silence | 2.327 | .06240 | 206/237 |
| Zero | 2.521 | .00479 | 265/256 |
These are actual low-foot-height horizontal displacement samples on the flat collision fixture; different gait phases and speed distributions mean this is a useful indicator, not exact contact-force or all-terrain IK equivalence. Residual p90 slip remains, no global foot-lock claim. Original source and saved builds preserved.
