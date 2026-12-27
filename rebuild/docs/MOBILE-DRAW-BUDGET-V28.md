# Mobile draw budget — v20.8 QA

Baseline: v20.7 a41347dbe5d6c9c055b25545ab59fe9ebf41eaae. Original official main remains untouched. This is a Performance-profile change; balanced and quality retain original dynamic vector rendering and original material detail.

## Measurement-driven changes

A fixed actual Godot WebGL capture at 1280×720 with the default Iron City FPP pose, after 30 actual physics frames. In independent visibility experiments the largest measured submission costs were HUD and destructible meshes. Hiding each group in isolation identifies potential submission work, not GPU time; world rendering and HUD may overlap. The improved build:

- Uses original oversampled vector textures for the stationary reticle and joystick. Dynamic combat feedback remains drawn independently. Ready cooldown indicators use a single composited stroke. HUD shadows are omitted on Performance only; dark backplates and all touch geometry stay.
- Groups intact destructible support surfaces per existing material. Original fragment meshes and colliders remain for physical destruction. Cached visual mesh is excluded from effect traversal. Geometry triangles and bounds are verified against the originals.
- Limits distant diegetic signs by conservative visibility range with hysteresis; HUD objective labels and target markers are not culled.

Actual matched Godot draw calls: 289 → 191 (-33.91%); total primitives: 59,714 → 55,282. HUD delta 135 → 80, prop render group 60 → 31, static diegetic labels 20 → 4. FPP gear 24, eight world batches and eight objective-label submissions remain unchanged. Draw counts are not CPU/GPU duration or physical FPS. Both comparison poses are visual fixtures, not gameplay. The unchanged collision shapes and fragmentation paths are independently verified by mobile_draw_budget_gate.gd, including exact intact mesh triangle count and world-space bounds in all five sectors.

## References
- Godot: visibility ranges and hysteresis — https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html
- Godot: custom drawing in 2D — https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html
- Godot: GPU optimization — https://docs.godotengine.org/en/latest/tutorials/performance/gpu_optimization.html
- Epic: mobile optimization in Fortnite — https://dev.epicgames.com/documentation/fortnite/mobile-optimization-in-fortnite?lang=en-US

This candidate remains subject to Android physical-device acceptance, an independent human campaign and sustained performance validation. No change to condition for release.

A full-frame matched pixel metric showed mean absolute RGB difference 0.203/255, and 0.474% of pixels exceeded 10 levels in any RGB channel. Central-world crop 0.189/255. Actual screenshot review preserves the joystick shape, controls, crosshair, near mission lock and silhouette. This is a near-match for a single pose, not proof that every camera view is identical. Distant diegetic signs are intentionally removed in Performance, without removing mission cues.

## ABBA measurement (software renderer, not a phone)
After a 30-frame warmup, sampled 80 actual frame_post_draw intervals for each run. A1 8.434 FPS, B1 10.037, B2 10.009, A2 8.802. Average actual FPS 8.618 → 10.023 (+16.30%). Mean per-run p95 was 168.29 → 184.84 ms: the frame tail did not improve consistently; do not claim smoother p95. All four runs preserve identical camera and screenshot layout, with no reported script or shader errors. Raw frame samples are in mobile-draw-profile-v28.json.

## Signed Android virtual test
Actual free Spark matrix: https://console.firebase.google.com/project/ultra-pulse-qa/testlab/histories/bh.83a0e7d869fe7345/matrices/5868695750932086212/details
APK SHA256 733f0fe9199ec4aecd817adc6f6d7b24184cc06a02df27baf6c01e8d19e7415b.
API34 Medium Phone ARM landscape, 90/91. Camera toggles, 7.04m touchscreen locomotion, native Back, Arabic, shield, arc and actual footfall accepted by mixer all passed. FPP 8.13 FPS /200 draw calls, TPP 9.84 FPS /204 draws, compared to prior virtual v27 6.56 /295 and 7.40 /292. First playable 13.243s versus 14.257s. One failed threshold: both modes >=30 FPS. The actual virtual test failed this threshold; no physical device claim. Frame-time tails remain significantly uneven.
