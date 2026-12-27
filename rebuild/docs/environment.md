# ScrapStorm — Sector environments and original world art

## Scope and provenance

This is a new, original, deterministic Godot 4.8 Compatibility environment
production pass for the rebuild. It preserves the five V19 sector identities
and the story premise of a city housed inside a starship. No legacy KayKit
environment geometry, third-party models, textures, imagery, or music is used in
this environment module. Primitive meshes are authored into new mechanical
assemblies; original world-space shaders provide distinctly patterned surfaces,
celestial scenery and a modest additive atmospheric beam. It is not a claim of
hand-sculpted AAA art, infinite open world, or final device acceptance.

- Production builder: `game/world/world.gd`
- Original shaders: `game/assets/environment/*.gdshader`
- Standalone native geometric QA and reproducible scripts:
  `tools/environment`
- Authoritative gameplay presentation is the integrated Godot project. The
  Blender CPU artistic-review images are a separate diagnostic approximation
  of the exact assembled geometry and transforms, not direct Godot screenshots.

## Production art direction

| Sector | Primary silhouette | Material and illumination | Main landmark |
| --- | --- | --- | --- |
| Iron City (IC–01) | Asymmetrical six-installation foundry city: twin casting furnace, armored staggered archive, cantilevered salvage crane, Nora's elevated habitation, tall pressure stack, distant memory archive. Actual layered hull canopy and suspended load frames. | Dark blue/slate oxidized alloy, copper and warm amber machinery, cool edge strips, dark blue haze and localized stylized beams. Metered smaller plating, painted safety zones, recessed avenue tracks. | Foundry Gate — radial locking ring, armored blast door and huge slanted supports. |
| Rust Desert (RD–02) | Ochre cargo-bay dunes, asymmetric rail-mounted ore extractor, pressure/refinery towers, layered exterior piping, suspended roof shells. | Distinct wind-ripple/sediment floor material, rust and burnished brass, orange process windows, rail-like inlaid avenue paths. | Cinder Exchange — vertical furnace and concentric pressure seals. |
| Frost Garden (FG–03) | Cryogenic greenhouse ribs, asymmetrical radial conservatory and gem-tree, ceramic hexagonal garden islands and crystalline flora. | Fractured ice pattern instead of copied metal panels, cold cyan/ice lighting and circular navigation motifs. | Seed Archive — radial dome and crystalline seed spire. |
| The Deep (DP–04) | Pressurized coolant reservoirs, turbine/filter intake shed, tall twin pressure tanks, suspended dual conduits, tight dark overhead framing. | Dark anti-slip metal floor, sealed water-like basins, cyan and magenta localized atmospheric beams and emergency valves. | Pressure Sanctum — nested industrial seals and a heavy lock mechanism. |
| Edge of the Ship (ES–05) | Exterior orbital deck, original solar arrays, ceramic pylons and concave geometric dish with radial antenna feed supports. | Interlocking hull panels, cool silver/teal/amber, original procedural star sky and distant fictional blue planet. | Helm Observatory — concentric orbital navigation structure. |

The first four sectors contain opaque roof plates and heavy suspended structural
frames. The roof plates are intentionally excluded from directional-shadow
casting, as the lighting represents large practical emitters below the hull;
this avoids turning the walkable play space into a black shadow. Both central
Iron City roof shutters are real independent visual meshes. Their closed
positions are x = ±3.50 m, open positions x = ±9.38 m. Opening reveals a separate
procedural star sky resource; closing is reversible.
`set_roof_open(true, true)` also provides an optional 1.85 s cinematic tween.
The campaign owns when this happens; the environment does not change story state.

The atmospheric shafts are deliberately inexpensive additive cones with fading
edges, not a false claim of physically simulated volumetric fog on the
Compatibility renderer. The Deep reservoirs are sealed scenic coolant
installations with visible collision rims, not a swimming system.

## Integration contract and responsive geometry

`load("res://world/world.gd").new()` extends Node3D. Call
`build_sector(index)` for indices 0–4. A successful build returns:

- `spawn`: Vector3(0, 0.15, 32), facing −Z by the player controller.
- `objective_positions`: 5 clear anchors, varied route ordering per sector.
- `enemy_positions`: 6 clear combat anchors.
- `landmark`, `sector_name`, `sector_code`, and diagnostic `build_report`.
- `bounds`: Rect2(-40, -40, 80, 80), collision floor datum Y = 0.
- An invalid index returns an empty dictionary and leaves the active world intact.

Each build owns only a generated Node3D and deletes its previous generated
children. It does not load or write saved games or modify game/player state.
Major walls, structures, planted islands, machinery, and physical boundaries
are collidable on the world collision layer 1. Painted wayfinding, high
overhead parts, cable trim, and distant celestial geometry are scenic.
Coordinates are intentionally clear on the main avenue and cross courts.

Each sector has 8 individually removable salvage caches. In Iron City there are
also **3 actual 5.1m-tall RoofLockSupports** at (3,0,19), (−17,0,10), and
(17,0,−1), tagged `story_support=true`, intended for the first chapter’s
demolition objective. Other sectors contain two optional distinct machines
each: Cinder Governors, Cryo Conduits, Pressure Regulators, Thermal Relays.
All 51 objects (40 caches + 11 machines/supports) are separate StaticBody3D
nodes in group `destructible`. They expose positive integer HP, max HP,
salvage metadata, sector and optional family/scale tags. Tall supports have
named independent visual parts (`MainLoadColumn`, `LoadBrace_*`, `Crown`)
for real visual debris extraction by the integrated damage system.
The world module itself does not fake destruction or drive the damage system.

The animated axial fans in foundries, rust excavator and pressure intake rotate
on actual process frames; scenery is otherwise deterministic. A small number
of cover carts, barriers and service bundles enrich side courts while
retaining physical accessibility.

## Performance-conscious implementation

- Batch repeating static geometry by primitive mesh and material with
  MultiMesh. Exact source transforms are retained in the builder for offline
  review. The headless dummy renderer returns identity on GPU instance getter;
  this is why GPU presentation must be tested through actual Godot rendering.
- Each set of 60 distant roof plates merges by material into 9 actual mesh
  submissions, preserving all 720 triangles and shutter transforms.
- Each eight-cache family packs its 13 separate authored visible pieces into
  **two** vertex-colored immutable mesh resources per cache (108 body + 48 mark
  triangles). This retains independent collision/removal and all 156 triangles,
  saves repeated mesh resources and reduces cache mesh submissions
  from 13 × 8 = 104 to 2 × 8 = 16 per sector.
- Story support meshes remain separately named so the game's debris system
  can use actual pieces. Compact off-axis collision bounds rather than dense
  render-mesh collisions are used for navigation.
- Standard material colors use a compact palette. Four original small shaders
  produce floor pattern, orbit sky, planet and localized light shafts.
  There are no baked multi-megabyte environment textures.
- Main sector key light with 2 split shadows and few localized shadowless
  practicals. No high-cost ray tracing, global volumetric fog, or GPU compute.

## Native QA gate

Command:

```sh
tools/environment/run_sector_qa.sh
```

This creates an isolated temporary Godot project and fresh QA HOME. It uses
Godot 4.8-stable.official 6b1d9928d, engine physics queries with actual
CapsuleShape3D radius 0.40m/height 1.80m, real ray-to-datum floor checks,
four-neighbour 1m conservative walkable-space flood fill with edge midpoint
collision checks, full shaped collision overlap checks and real process frames.

**579 checks passed, zero failures.** Earlier checks exposed actual physical
cache overlaps against the Deep lamp and reservoir and newly-added Iron
service bundle, and these positions were corrected and retested. The final
QA executes every sector from a freshly built world, verifies all 55 player
objective/combat anchors and all 51 independently collidable destructibles,
all 20 sector boundaries, packed geometry, cache colors, rotor motion, exact
roof shutter travel, focal-star shader enablement, reversible sky fog, and physical clearance on removal of one support. It
also verifies invalid-index preservation and clean sector replacement.

| Sector | Reachable sampled 1m cells | Static batches | Individual mesh instances | Total world mesh triangles* | Collision shapes | Destructibles |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Iron City | 4,305 | 30 | 88 | 23,474 | 89 | 11 |
| Rust Desert | 4,213 | 27 | 55 | 26,398 | 68 | 10 |
| Frost Garden | 4,357 | 24 | 44 | 32,032 | 40 | 10 |
| The Deep | 4,283 | 23 | 51 | 22,302 | 64 | 10 |
| Edge of the Ship | 4,784 | 26 | 38 | 17,330 | 44 | 10 |

*Triangle counts are exact mesh face counts from the headless scene graph
(static batch instance multipliers plus individual geometry). They exclude
actors, dynamic gameplay effects, text rendering, sky shader, and renderer
shadow pass amplification. These are not FPS or GPU draw-call measurements.

Raw JSON/log in `tools/environment/evidence/sector-native-qa.*`.
The one warning about invalid index −1 is intentional negative-path QA.
No Godot parse or runtime geometry errors were observed in this gate.

## Artistic QA and limitations

The first native WebGL visual review found overly bright gray city lighting,
repeated office-like towers and empty overhead space. The large second pass
replaced that massing, deepened palette and fog, installed actual canopy,
lower suspended structure, asymmetric machinery and contrasting practical
lights. A further pass added distinct landmarks to the other sectors and
reduced overhead/prop submission cost. Root integration owns the final
native Godot WebGL captures and APK/device checks. The standalone native
environment headless tests validate geometry/collision, not pixels.

The companion pre-calibration CPU render script reconstructs all generated mesh vertices,
indices, UVs, material palette and source transform arrays in Blender Cycles;
the floor pattern is translated to a CPU material, atmosphere and procedural
planet are approximations, and GPU additive shafts are intentionally omitted.
Its captures use a 960×540 eye-level and separate elevated review frame. The saved CPU art-review sheets represent the geometry immediately before the final native brightness calibration; use native after screenshots for the final lighting and planet/roof sky. The geometry itself is unchanged by calibration. These are **Blender CPU
art-review reconstructions**, not in-game proof. They are useful only for
silhouette, scale, material composition and checking that authored geometry
exists. The source geometry is actual production geometry, not concept art.

```sh
tools/environment/run_art_review.sh
```

Desktop Xorg dummy rendering was attempted but the environment denied UNIX
socket creation. Actual native Godot WebGL screenshots are provided by a
separate isolated environment fixture, plus the root's integrated game WebGL
captures. They are not physical Android validation. Physical Android
performance, lighting, touch, memory and full campaign gameplay remain
separate acceptance gates.

### Final native WebGL fixture correction gate

All eleven real Godot 4.8 Compatibility WebGL images were obtained in the
isolated environment-only scene on Chromium/SwiftShader (five entry cameras,
five elevated detail cameras, one opened Iron roof). No engine, shader or
browser-console errors were reported. A screenshot timeout during the first
calibrated batch caused a partial capture; the missing frames were completed
using the same production sources, with the original timeout records retained.
The first matched render identified two excessive floor highlight bands:

| Sector | Before | After | Median display RGB before → after |
|---|---:|---:|---|
| Rust Desert | 74.23% | 0.54% | 255,170,84 → 154,107,67 |
| Frost Garden | 91.53% | 2.12% | 138,244,255 → 75,144,179 |

These are percentages of pixels with **any display RGB channel ≥250** in the
floor-dominant lower band (1280×720, y=485–719), not material-segmented
measurements, physical luminance, or a frame-rate test. Other sectors retained
exactly their previous band measurements (Iron 0.50%, Deep 0.64%, Edge 3.49%).
The calibrated screenshots preserve the warm ochre and cold blue visual
identities, respectively. The visible longitudinal discontinuity on the
fictional Edge planet was removed by using 3D local-direction shader noise;
opening the Iron canopy now reveals stars and a focal white star instead of
uniform fog-blue. These corrections were inspected in the real renderer.
The latest native collision/geometry suite passed 579/579 checks again.

Reproduction: `tools/environment/run_web_render_fixture.sh` uses the Godot 4.8
web_nothreads export template, Chromium, and Playwright. Specific paths are
configurable via the environment variables documented within the runner.
The actual evidence is under `tools/environment/evidence/webgl/`, its
pre-calibration comparison under `webgl-before-calibration/`, the matched
measurement in `webgl-floor-comparison.json`, and the curated native sheets
`webgl-entry-review.png`, `webgl-detail-review.png` and
`webgl-roof-planet-before-after.png`. Those are environment-only fixtures,
not complete playthroughs or physical Android acceptance. The four original
shaders, geometry source, QA sources and final evidence can be validated
against `tools/environment/evidence/SHA256SUMS`.
