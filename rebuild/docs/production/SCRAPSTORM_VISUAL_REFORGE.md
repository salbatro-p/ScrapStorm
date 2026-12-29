# ScrapStorm – environmental identity reforge (art candidate)

This is an original **environment art rework**, not a claim of AAA certification or a reskin of the other games. All architecture, procedural surfaces, and panoramic environments were created specifically for ScrapStorm. Existing mission geometry, collision, spawn coordinates, dynamic puzzle systems, and saves are left intact. The work deliberately does **not** claim that the underlying old terrain topology became open-world terrain: the first five physical sectors remain their existing 80m-square playable arenas. Their visual silhouettes, ceiling profiles, floor compositions and world lighting are changed without silently changing physics.

## Design language: Asterion's failed infrastructure

| Sector | Unique environment language | Newly modeled structural landmark | HDRI narrative |
|---|---|---|---|
| Iron City | Industrial crane and rail structure; dense urban frames | Tall suspended crane rails and cargo carriage, original story roof retained | Freight megacity with a broken railway |
| Rust Desert | Wind-cut sediment, eroded embedded rail and exposed excavator | Uneven stacked strata and dragline | Mineral excavation horizon |
| Frost Garden | Organic branches / greenhouse ribs; branching inlaid ground | Arched conservatory vault and glacial crystals | Frozen greenhouse and alpine roots |
| The Deep | Transverse pressure-vessel ground ribs and circular cross-sections | Massive round bulkheads and longitudinal pressure pipes | Abyssal pressure chamber |
| Edge of Ship | Exposed orbital deck, sail/radiator geometry | Tether gantries and solar radiator silhouette beyond railing | Fictional orbital ring and gas giant |
| Echolight Basin | Asymmetrical impact geology and leaning spires | Crystal forest beyond the playable bounds | Obsidian impact basin |
| Folded Harbor | Wrecked ship ribs and tide-scoured industrial remains | Anchored broken hull exoskeleton outside forge paths | Distant drowned shipyard |
| Meridian Vault | Precision optical porcelain, lens/aperture language | External iris monument distinct from playable prism | Light archive / optical lens corridor |
| Cinder Gyre | Heat exchanger exhaust crown and furnace fins | Exterior chimneys with distinct thermal architecture | Thermal engine ravine |
| Iteration Foundry | Manufacturing cradle rails and mechanical assembly | Articulated mechanical frame outside maintenance ducts | Suspended industrial fabrication assembly |
| Orison Array | Signal receiver and thin acoustic trusses | Overhead communication branches + signal inlay | Listening dishes on a remote array |

## Production pipeline and rationale

- **Actual HDRI**: editable Blender scenes in `tools/environment/reforge_hdri_sources/`, with 3D objects, scene-linear, half-float OpenEXR renders and physically rendered lights. Runtime textures are genuine Radiance RGBE `.hdr` with measured values greater than 1.0, not JPEG/PNG images called “HDRI.” The 20-sample source render is a practical candidate, not film-production-quality lighting certification. Lower-radiance profiles are area averages of the EXR in linear colour, not an SDR tone-map.
- Each panoramic set now contains individually authored side/rear silhouettes in addition to the primary forward composition. The native Godot visual review of the first pass rejected empty lateral horizons and fog which hid the HDR scene (especially Rust).
- **Realtime geometry**: sector-specific assemblies contain real 3D positions, silhouettes, and materials. Separate opaque and emissive surfaces share one geometry assembly (maximum two extra draw submissions if visible). No invisible physical additions, fake traversable paths, or teleported destinations. Profile changes reuse geometry and modify shading only.
- **Original relief textures**: 11 separate 512×512 tileable material pairs, generated using periodic procedural fields in the authored production script. Vertex colors establish broad readable structural identity, low profile uses the albedo texture, higher profiles add a height-derived tangent normal. Rust floor uses a continuous sediment material rather than the old checkerboard; Frost and Deep use distinct branching/crystal and pressure-deck patterns. Navigation chevrons remain.
- **Lighting**: depth haze stays on actual scene geometry with much lower fog contribution on the new HDR panorama. Performance maintains the authored ambient lights, disables sky reflections, uses a 1024×512 HDR and 64px radiance cubemap. Higher profiles keep the same sky material, use a higher-resolution HDR/128px radiance, and blend 20% sky contribution into the ambient lighting and reflect the HDR while retaining existing practical lights. Iron City's story-triggered opened roof uses an additional original eclipse HDRI, distinct from Edge of Ship, and stays separate and is not overwritten by profile switches. 
- **Reference-backed practice**: use true HDR formats and select sky irradiance/reflection source and appropriate radiance size per [Godot Environment and post-processing](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html), [PanoramaSkyMaterial](https://docs.godotengine.org/en/stable/classes/class_panoramaskymaterial.html), and [Sky](https://docs.godotengine.org/en/stable/classes/class_sky.html). Author and review HDRI in context of scene lighting rather than call a background image an HDRI; see [Epic HDRI Backdrop](https://dev.epicgames.com/documentation/en-us/unreal-engine/hdri-backdrop-in-unreal-engine). Balance static batching against culling per [Godot GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html) and [Arm Mali rendering pipeline performance](https://developer.arm.com/community/arm-community-blogs/b/mobile-graphics-and-gaming-blog/posts/mali-performance-1-checking-the-pipeline). Because the existing world uses batched geometry, the new silhouettes are packed without rewriting gameplay collision.

## Reproduce

From project root, using Blender 4.3+ and Python with NumPy/Pillow:

```
blender --background --factory-startup --python tools/environment/build_reforge_hdri.py
blender --background --factory-startup --python tools/environment/build_reforge_open_roof.py
blender --background --factory-startup --python tools/environment/derive_reforge_hdr_profiles.py
python tools/environment/verify_reforge_hdri.py
python tools/environment/build_reforge_surface_materials.py
godot --headless --path game --editor --import --quit
godot --headless --path game -s tests/reforge_sector_identity_gate.gd
```

The HDR production script skips already rendered source scenes by default; `REFORGE_FORCE=1` re-renders. Append `-- 7` to render only the Meridian scene. The low-profile derivation script uses area-weighted resampling of the actual EXR scene radiance.

## QA evidence and limits

- Independent exact collision/route fingerprint comparison uses the production `build_sector` entry points on the immutable v22.34 baseline and on the candidate; compares all 11 static/global collider transforms, classes, debug bounds, disabled flags, spawn/mission/enemy positions, and physical bounds.
- The native rendering evidence uses the game's actual `main.tscn`, restored valid QA chapter snapshots, then production `_start_chapter` and HUD chapter begin action. Captures are from the player camera at matching spawn poses and controlled pitch (0.03 or 0.35 radians) rather than concept images, without claiming that scripted snapshots are complete playthroughs.
- Local renderer is Mesa llvmpipe software OpenGL, not a Samsung GPU. Render-call/triangle readings are actual local frame counters, not a phone FPS result. Mobile GPU performance and thermals remain a physical-device acceptance gate.
- A visual candidate can demonstrate significantly differentiated world identities while **still falling below the desired high-end 2027 AAA art reference**. No claim that the entire terrain, palette, hero geometry, story or UI is finished. Later production should replace additional common modular architecture with fully authored high-detail sets while preserving mission routing and test each on actual devices.

### Foreground acceptance correction (second pass)

The first captured A/B sheet improved sky and silhouettes, but the warehouse-like foreground and circular locks remained too similar. That pass was not accepted as sufficient. A second pass explicitly replaces the previous render records for:

- Rust Desert's five refinery towers with original textured, layered sediment forms and ore-extraction elements, plus a noncircular kiln shutter.
- Frost Garden's three linear greenhouses and one radial conservatory with asymmetrical branching leaf-ribs, organically faceted plants and an elongated seed archive casing instead of a repeated circular lock.
- The Deep's two main pressure tanks with segmented, ribbed pressure hulls and colored seams.
- The shared perimeter wall skins of all three sectors, replacing the same horizontal warehouse spans with strata, opaque cryogenic membrane/branching petals, or segmented hull arc panels respectively.

The former builder functions still execute their original **collision calls**; only their selected static render records are suppressed. Existing signs, interactables, mission marks and exact physical walls remain. Every replacement foreground assembly adds at most two static draw submissions of its own while removing old repeated mesh records. The physical ground still uses its existing original floor collider, not fabricated elevation. New Rust/Frost/Deep ground relief, inlays, and materials change the visual reading from the camera, not the physics.

The previously rendered Iron roof reveal was also rejected visually because the eclipsed source was completely obscured from the natural playable roof opening. The source scene was adjusted to reveal the actual corona ring in a production chapter-2 view from spawn. It remains a distinct 12th scene-linear HDR (not the Edge of Ship backdrop).

The final reproducible gate is 100/100 checks and the Radiance decoder gate is 12/12. Build-time signature comparison is taken immediately after each production builder returns, before dynamic bridges can move by a non-deterministic physics tick. All 11 world fingerprints match exactly. Fixed-FPS comparison is not a real-device FPS measurement.
