# ScrapStorm character LOD1 — distance production acceptance

Seven final V2 enemy assets now have their own explicit distance meshes under game/assets/characters/lod1/. The V2 close models, player and allies are unchanged. No runtime LOD switching was performed by this task. The renderer labels are **distance candidates**, not a phone performance claim.

## Original-source production

Generated from the same actual authored V2 geometry, joint locations and motion source. Reduced primitive tessellation and bevel segments; removed only very small non-emissive hardware detail; applied bounded decimation on individual retained solids. Preserved major plates, drapes, antennas, rib arcs, optics and role silhouette. All static portions on the same moving pivot merge into **one PBR material surface** instead of several materials. A tiny authored emission texture atlas maps UV interior tiles (UV gradients retained) to black or key glow colors and strength; COLOR_0 retains vertex base tints. Material roughness/metallic is unified at distance, and subpixel grain/fasteners/treads were simplified; actual color and emission remain legible in the measured frames.

## Binary and runtime metrics

| Actor | Triangles near → LOD1 | Material surfaces near → LOD1 | Worst AABB edge difference | Front / side projected IoU |
|---|---:|---:|---:|---:|
| patrol | 6,424 → 1,954 (69.6%) | 8 → 4 | 2.7 mm | 0.994 / 0.989 |
| erased | 25,086 → 7,624 (69.6%) | 39 → 15 | 37.1 mm | 0.970 / 0.966 |
| beast | 14,672 → 5,004 (65.9%) | 22 → 16 | 1.4 mm | 0.988 / 0.989 |
| rust | 28,972 → 8,722 (69.9%) | 28 → 15 | 46.5 mm | 0.992 / 0.988 |
| silence | 19,928 → 6,532 (67.2%) | 39 → 15 | 45.9 mm | 0.968 / 0.968 |
| zero | 29,028 → 8,012 (72.4%) | 31 → 15 | 1.0 mm | 0.991 / 0.989 |
| captain | 23,804 → 7,546 (68.3%) | 30 → 15 | 5.6 mm | 0.992 / 0.990 |

Across one instance of each actor: **147,914 → 45,394 triangles (69.3% reduction)**; **197 → 95 material surfaces (51.8% reduction)**. Surface count is not measured CPU/GPU draw calls. Exact individual hashes, byte counts, rest transforms, bounds, clip channels, UV/atlas status and reductions are in character-lod1-metrics.json. 7/7 actual close-up file SHA-256 verified unchanged. All 251 actual glTF animation channels match original clip samples and times; node names and rest pivot transforms match max float error 0. This is exact rig/clip parity, not only name equality.

## Native Godot 4.8 Compatibility — actually executed in separate QA project

All fourteen near/LOD scenes imported and instantiated. Each LOD rigid mesh has one actual surface; material uses vertex-color albedo and non-null emissive texture. Matched native animation duration and four sampled torso poses for each of five clips. **0 gate failures**, no Godot import warning/errors observed. Logs character-lod1-import.log and character-lod1-runtime.log. The imported node surface counts independently match the binary counts in the table.

## Matched distance visual gate

Actual re-imported GLB renders (Blender 4.3.2 Cycles, 960×540, transparent foreground) at fixed 12m perspective with matched near/LOD camera target, 27mm lens, 7° elevation and 25°/102° azimuth. No scale normalization between near/LOD versions. 14 view pairs, all foreground-mask overlaps (alpha >127) above .94; min IoU 0.96618, mean 0.98400. See character-lod1-distance-sheet.png (1:1 pixel crops, no rescaling), all 28 raw PNGs in character-lod1-renders/, and per-view area/color difference fields in character-lod1-silhouette.json. The color difference reflects material simplification and removed fine wear; do not substitute at close cinematic distance. Visually readable emissive eyes/cores and silhouette are retained at the tested distance. Actual frame time, shader cache, population and swap continuity remain integrated-game/device QA tasks.

## Reproduction (from rebuild)

    blender -b --factory-startup -t 6 --python tools/characters/build_lod1.py
    python tools/characters/validate_lod1.py
    blender -b --factory-startup -t 6 --python tools/characters/render_lod1.py
    python tools/characters/create_lod1_evidence.py

SCRAP_LOD_OUT permits isolated stages; SCRAP_LOD_ACTORS accepts comma-separated subset; SCRAP_LOD_METRICS and SCRAP_LOD_RENDER_OUT override evidence paths. For native isolated test, copy seven near and seven LOD models into assets/near and assets/lod1 and the script tools/characters/validate_lod1_runtime.gd into project root. Run headless import, then run the script; no original game saves are touched.
