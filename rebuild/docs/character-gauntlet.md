# ScrapStorm — Saqr first-person spark gauntlet (V2)

Original dedicated close-camera right arm/hand art, separate from the body model. Not a box proxy. Worn ceramic/bronze curved forearm, actual layered contoured side and dorsal casings, open metal rear cuff with recessed carbon connection, heat-sink vents, sculpted service rails, keeper bolts, eleven engraved attempt marks, contained amber optic with circular protective ring, mechanical wrist and actual hand. Three fingers plus opposable thumb follow the Saqr roster model. Finger base/tip pivots and distinct palm/wrist articulation can open and close. No prohibited real-world device; it is fictional game art.

An initial render caught clipping on the dorsal/palm shell and a too-solid rear cap. V2 raises the shaped plates above their substrate (no dark clipping islands) and makes the visible rear cuff annular.

## Exact actual glTF dimensions (validated)

- File: game/assets/characters/hero_gauntlet.glb
- SHA-256: 05bb992293b45a08c7e50c6d7624229621b1335639d8c63d5bba7a30cf5a4c5f
- 1,196,168 bytes; 19,776 triangles; 11 mesh nodes; 24 material surfaces.
- Godot local axes: +Y up, front -Z; rear origin z≈0. AABB min (-0.145,-0.123,-0.640), max (+0.145,+0.136,-0.004) meters; dimensions **0.290 × 0.259 × 0.636 m**.
- Art is a separate right-hand forearm/palm/fingers, not a whole avatar; no collision geometry.
- Independent Wrist and Palm node pivots; Finger.1/2/3.Base and .Tip; Thumb.Base/.Tip. Godot may sanitize periods; AnimationPlayer exact clip names: Idle, Strike, Magnet, Pulse, Shield.
- Idle subtly articulates fingers; Strike curls; Magnet opens/spreads; Pulse opens; Shield braces. Root recoil/camera and real power mechanics remain external, model only. Idle optional loop; others one-shot.
- Initial camera position recommendation given to gameplay: (0.26, -0.20, -0.48) m relative to camera with +0.14rad inward Y yaw and ~+0.07rad X base pitch. This is a candidate for visual tuning based on actual integrated viewport/HUD, not an acceptance result.

## Native Godot 4.8 isolated gate executed

Actual GLB imported and instantiated, AABB above, 11 mesh nodes/24 material surfaces, amber emitter imported. Found all five named animations and three independent finger tip pivots; their actual local transforms differ between Strike and Magnet midpoint. **0 failures**. Clean import/runtime logs character-gauntlet-import.log and character-gauntlet-runtime.log; binary metrics character-gauntlet-metrics.json. Full gameplay camera/HUD integration and Android GPU/power effects remain separate QA tasks.

## Reproduce (from rebuild)

    blender -b --factory-startup -t 6 --python tools/characters/build_hero_gauntlet.py
    python tools/characters/validate_gauntlet.py
    blender -b --factory-startup -t 6 --python tools/characters/render_gauntlet.py

SCRAP_GAUNTLET_OUT overrides staging path. SCRAP_GAUNTLET_RENDER_OUT overrides evidence output. Native test script tools/characters/validate_gauntlet_runtime.gd expects a separate Godot project with hero_gauntlet.glb and run script at its root.

Preserved V2 body and enemy models; no gameplay/UI code altered.

## Actual model render evidence

The final exported GLB was reimported into Blender 4.3.2 Cycles and inspected from three views: studio rear/side, hand-front close-up and simulated camera-local first person. The three actual 850×850 / 1280×720 PNGs are in character-gauntlet-render/. The camera frame is a neutral art preview with fixed camera offset; it is **not** a native gameplay or HUD screenshot. Integrated game camera must be tuned separately.
