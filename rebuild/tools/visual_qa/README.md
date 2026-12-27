# Signal Forge WebGL visual QA
This deterministic art fixture runs the actual runtime shader and visual nodes inside Iron City. It is not a gameplay route or a mobile FPS benchmark.

1. Copy the complete game to a separate scratch directory (do not edit production project or saves).
2. Copy `vfx_visual_fixture.gd` and `vfx_visual_fixture.tscn` into that copy's root; change `run/main_scene` in the isolated project.godot to `res://vfx_visual_fixture.tscn`.
3. Import with Godot 4.8, then export debug using the Web QA preset to a fresh output directory.
4. With Node.js and Playwright installed, run `node capture_vfx.cjs /path/to/web-output /path/to/evidence`. Optionally set CHROMIUM_BIN and SCRAPSTORM_PLAYWRIGHT_MODULE. The script serves the build on loopback only, captures nine actual engine frames at 1280×720, and writes raw console logs and stage list.
5. The fixture freezes physics and the effect phase deliberately for screenshots; treat the independent headless gameplay and physics gates separately.

## Matched materials gate
For the before/after material gate, copy `surface_fixture.gd` and its scene to the root of a clean isolated copy of each candidate. Set main_scene to `res://surface_fixture.tscn`; export debug Web QA separately. `node capture_surfaces.cjs <web directory> <evidence directory>` records both broad and near views of each of the five sectors; use identical camera and quality profile across versions. This fixture deliberately freezes world simulation; renderer statistics are not physical Android FPS.
