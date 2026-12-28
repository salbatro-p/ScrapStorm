# V62 — authored character readability, without an additional lighting pass

## Evidence and rationale
The original Erased and Rail Maw silhouettes were visible, but material detail in darker body regions was crushed, especially in mobile Performance mode. We compared the actual Godot 4.8 WebGL scene with the actor present and hidden in five existing sectors, then tried two offline color policies. We chose distinct policies: blue-rich dark paint/metal lift for Erased (B), and controlled mid-dark warm-palette lift for Rail Maw (A). Neither adds shaders, runtime lights, geometry, texture dimensions, extra materials, or draw calls. No global brightness change.

Primary references used:
- Epic Games, [Designing for Mobile in Fortnite](https://dev.epicgames.com/documentation/fortnite/designing-for-mobile-in-fortnite): mobile readability and clear character silhouettes.
- Epic Games, [Using Fresnel in Your Unreal Engine Materials](https://dev.epicgames.com/documentation/unreal-engine/using-fresnel-in-your-unreal-engine-materials?lang=en-US): separate characters from backgrounds without adding costly lights. We used a baked vertex-palette alternative, not a new Fresnel shader.
- Arm, [Real-Time 3D Art Best Practices: Lighting](https://developer.arm.com/-/media/Arm%20Developer%20Community/PDF/Unity/102109_0100_01_RealTime3dArtBestPractices_Lighting.pdf?revision=d17227e1-53df-43e9-8f2a-89b5687b275d): bake selective appearance where practical rather than adding per-object lights.
- Godot, [Optimizing 3D performance](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html): materials, draw calls, LOD and geometry costs.

## Acceptance
Six exact GLBs (Quality, Mobile, LOD1 for two roles), changed RGB bytes in COLOR_0 only. All JSON, animation, indices, positions, normals, UVs, noncolor bytes, textures and alpha unchanged. Original asset data retained in v22.21. Palette recipe and isolation validator in tools/characters.

Actual matched final/baseline native Godot WebGL render: 24 frames, 6 views with actor visible/hidden: 6 m Performance and Quality, 18 m actual Performance LOD1. Identical draw counts and same paths; 0 script/render errors. Dark-region median display luma on existing actor pixels (0–255 RGB-weighted; not a physical screen/WCAG metric):

| Role/Profile | Distance | Before | After | Draw calls unchanged | Mean separation to background before→after |
|---|---:|---:|---:|---:|---:|
| Erased Performance | 6m | 6.73 | 17.02 | 61 | 34.37→29.28 |
| Erased Quality | 6m | 28.25 | 30.17 | 301 | 46.50→43.82 |
| Erased Performance LOD1 | 18m | 19.72 | 26.74 | 67 | 25.70→22.03 |
| Rail Maw Performance | 6m | 10.20 | 21.67 | 59 | 49.99→40.30 |
| Rail Maw Quality | 6m | 19.37 | 24.68 | 191 | 60.95→55.72 |
| Rail Maw Performance LOD1 | 18m | 18.81 | 26.73 | 59 | 40.83→34.80 |

Tradeoff: darker armor detail is clearer, but mean absolute contrast against corresponding background pixels decreases. We reviewed actual comparison before acceptance; these are measured improvements in dark detail, not universal visibility improvement or validation by a human player. The world without actor differed by at most a few raster levels. No additional rendering claims. FPP/TPP story routes and all 153 native local invocations passed; all chapter results identical. New visuals not yet physically evaluated on Samsung.

## Limits
The v49 virtual instrumentation run separately validated Orison receiver and crossing but failed the 30FPS criterion (18.52/16.63). Protected v33 Samsung physical run separately in progress. Neither is v62 and neither proves v62 hardware acceptance.
