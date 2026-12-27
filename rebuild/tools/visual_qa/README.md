# Signal Forge WebGL visual QA
This deterministic art fixture runs the actual runtime shader and visual nodes inside Iron City. It is not a gameplay route or a mobile FPS benchmark.

1. Copy the complete game to a separate scratch directory (do not edit production project or saves).
2. Copy `vfx_visual_fixture.gd` and `vfx_visual_fixture.tscn` into that copy's root; change `run/main_scene` in the isolated project.godot to `res://vfx_visual_fixture.tscn`.
3. Import with Godot 4.8, then export debug using the Web QA preset to a fresh output directory.
4. With Node.js and Playwright installed, run `node capture_vfx.cjs /path/to/web-output /path/to/evidence`. Optionally set CHROMIUM_BIN and SCRAPSTORM_PLAYWRIGHT_MODULE. The script serves the build on loopback only, captures nine actual engine frames at 1280×720, and writes raw console logs and stage list.
5. The fixture freezes physics and the effect phase deliberately for screenshots; treat the independent headless gameplay and physics gates separately.

## Matched materials gate
For the before/after material gate, copy `surface_fixture.gd` and its scene to the root of a clean isolated copy of each candidate. Set main_scene to `res://surface_fixture.tscn`; export debug Web QA separately. `node capture_surfaces.cjs <web directory> <evidence directory>` records both broad and near views of each of the five sectors; use identical camera and quality profile across versions. This fixture deliberately freezes world simulation; renderer statistics are not physical Android FPS.

## Matched mobile submission budget
Copy render_profile_fixture.gd and its scene to the root of each isolated baseline/candidate game and set run/main_scene to res://render_profile_fixture.tscn. Import and export Web QA. Use capture_draw_profile.cjs with web directory/evidence directory; profiling hides each render group in isolation, not cumulatively. Use capture_steady_profile.cjs for 80 post-draw frame intervals after 30 warm-up frames. Run A–B–B–A in separate browser processes on the same machine, resolution and software renderer. Do not infer real device FPS; the fixed scene is a renderer workload, not a playthrough.

## Gauntlet atlas parity
Copy gauntlet_visual_fixture.gd and its scene to an isolated game root, select it as run/main_scene and export Web QA. capture_gauntlet_profiles.cjs records ten actual frames: each of the five original animation clips at its midpoint, full versus mobile mesh resources with the same Performance lighting. The fixture freezes physics / animation intentionally. The production profile swap keeps the same live animation nodes.

## v33 matched comparisons
Copy `afterlight_geometry_fixture.gd/.tscn` or `harbor_deck_finish_fixture.gd/.tscn` into the root of a disposable copy of game, set its project main scene to the copied fixture, import/export Web QA, then run `capture_harbor_and_actors.cjs <export-directory> <output-directory>` with Chromium/Playwright. These fixtures freeze movement/AI and switch only rendered geometry/texture or independently measured 3D scale; they are not independent campaigns. Stages 0–3 are A–B–B–A, 4–7 close-up comparisons, 8–9 profile views. Do not ship fixture main scenes or reinterpret SwiftShader FPS as Android measurements.
