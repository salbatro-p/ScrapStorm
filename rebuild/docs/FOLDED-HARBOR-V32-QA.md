# v21.2 Folded Harbor — QA candidate, not release acceptance
## Scope
14 chapter campaign including two original new arcs; Echo Thread and Lattice Forge are one distinct ability per added arc. Both require physical gameplay, not a cosmetic unlock. Archive shows only visited chapters, found records, choices and abilities. Two original live-engine arrival cutscenes (skippable). Harbor 118×110m, 2 flood channels, 12 destructibles, 744 static instances, actual floor and collision. Tide Warden distinct original animated GLB. Original endings are preserved.
## Evidence
- Engine import on Godot 4.8; 38 regression scripts exit 0 including UI. Persistence gate has one deliberate injected storage error, not an unhandled app error.
- Harbor physics 26/26; campaign 40/40, 126.65m actual movement with fixture; actor packing 81/81; archive 8305/8305; cinematic 12/12.
- Unseeded automated actual controls: 14 chapters, 1550.843m, 429 real actions, 334.467 simulation seconds; no teleport/direct HP writes/debug grants. Not a human playthrough.
- WebGL 10 actual staged Harbor and Archive images (fixture, not an independent playthrough); zero reported engine/shader errors. 11 full-detail mobile variants: surface total 323→200, exact geometry and original animated joints. Quality materials remain. Packed sampled colors approximate source grain; matched silhouettes IoU 0.99655–1.
- Native Android virtual: 232/233, first Afterlight instrument actual movement 30.86m, Thread channel 0.95s, FPP/TPP/FPP. Only performance assertion failed. FPS base 7.35/8.34, Afterlight 5.63/8.41. No physical Galaxy A13 acceptance. See raw transcribed native log.
- Controlled SwiftShader static component profiling, not phone FPS: base 8.12/7.72 FPS, no HUD 9.07, no actors 9.87, 3D scale .55 9.40; diagnostic hidden components are NOT production modifications. This says performance is mixed, while frame tails varied. Do not attribute the virtual bottleneck solely to any one component.
## Art/production
All new geometry, UI symbols and nonmusical sound effects generated/authored for this project. New story themes inspired by several films, no borrowed plot/characters/assets. Quality is project QA, not a claim of AAA certification. Further real-device performance, human playtest, rendered Harbor device verification and long-run battery remain required.
