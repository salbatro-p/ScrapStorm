# v20.9 QA — Live language and articulated mobile materials

Parent candidate v20.8: eab88fdfc14f1213a8ca291cd529af74a0e5ca85.
 
## Real localization defect
World markers were localized only at creation; damage captions, opened conduits, radio and temporary notices could remain in the previous language after the user changed it mid-play. The same isolated fixture exposed ten failing assertions on v28 (35/45). V29 stores EN/AR pairs for live captions and active messages, refreshes in place, preserves the exact remaining duration, damage, progress, positions, completed state, and relay locks. 45/45 in native engine, and 36/36 on actual WebGL touch route, no browser/engine errors. Android's native runner adds two assertions: the four actual visible markers matched the selected Arabic language and real Arabic glyphs were recorded. This is app-owned live marker text, not translated diegetic historical signage.

## Mobile gauntlet atlas experiment
Original GLB SHA256 05bb992293b45a08c7e50c6d7624229621b1335639d8c63d5bba7a30cf5a4c5f unchanged. Authored 128x128 texture grains use wrap-padded 384x384 texture tiles; UV overflow 0.1104 fits 32px repeat gutters. No geometry decimation: 19,776 indexed triangles, 24,097 vertices, 22 nodes, all 44 animation channels and original positions/normals/colors/index topology. 24 original surfaces → 11 in Performance via merged per-joint material. Quality/Balanced restore original resources in place with identical joints, pose and animation timing. Independent array validator 270/270; actual engine gate 97/97.
 
Actual WebGL matched FPP across five original clips at their midpoints: 191 →178 draw calls; 55,282 total primitives unchanged. Full frame MAE 0.00734–0.00754 levels out of 255; actual gear crop 0.01274–0.01353. Under 0.028% of crop pixels changed >10 in any channel. Ten snapshots compare the same world/camera with the same Performance lighting. This confirms matched-pose visual parity and submission reduction, **not a physical FPS improvement**. The v29 combined diffuse/emissive/ORM material is an experiment pending the speed gate.

## Exact native Android result
APK SHA256 913f6cd26ee9912a12de48e5b1f0d02c9951b3f396cff7492e965eee2c5cc5f6.
[Firebase matrix](https://console.firebase.google.com/project/ultra-pulse-qa/testlab/histories/bh.83a0e7d869fe7345/matrices/8529606374945789822/details), Medium Phone ARM virtual API34, 92/93 checks. Actual movement 8.386m, FPP/TPP/back and localized markers 4/4, sound footfall, shield and strike. Only 30FPS threshold failed.
 
FPP 6.07 FPS/187 draws and TPP 6.97 FPS/203 draws versus prior v28 8.13/9.84 FPS, 200/204 draws. First playable load 24.079s versus 13.243s. The native virtual result is worse even though same FPP primitives and 13 fewer calls; it is not evidence of a faster game. TPP gear is hidden and TPP also worsened, so one run cannot isolate atlas cost or host variation. Further isolated material and physical retesting required. No Android physical gate pass or release approval.
