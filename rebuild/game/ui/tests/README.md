# UI verification

## Native headless
From the game root:
    godot --headless --path . --script res://ui/tests/ui_gate.gd

The script creates native SubViewports, not synthetic screenshot HTML. Pass/fail and per-state diagnostics are printed as UI_GATE_RESULT and UI_GATE lines. gate-result.json records the latest verified run. The script must remain outside production runtime routes.

## Rendered UI fixture
web_fixture.tscn and web_fixture.gd are an isolated interactive preview of the actual HUD code using non-gameplay sample data and a flat neutral background. The title conditionally uses title_art.jpg if present. Run the scene directly in Godot or export a temporary project that uses this fixture as its main scene:
1. Copy ui/, assets/ui/ and a minimal project.godot to a temporary directory. Set application/run/main_scene to res://ui/tests/web_fixture.tscn, viewport 1280x720 canvas_items keep (fixture-only letterbox; production uses expand), GL Compatibility, ETC2/ASTC texture compression enabled.
2. Use official Godot 4.8 Web export templates and export a Web preset with threads disabled. Ensure the fixture is included by this temporary export (production exports instead exclude ui/tests/*).
3. With Playwright installed (or PLAYWRIGHT_MODULE path set), run:
    CHROMIUM_PATH=/path/to/chromium node web_capture.cjs /tmp/export /tmp/evidence
   The local HTTP server is started in the same process and bound only to loopback.
4. Results include actual Godot WebGL screenshots and state/log JSON at 1280x720, 720x405 and 1600x720, English and Arabic, plus real browser-emulated touchscreen actions on the WebGL canvas. Screenshot backgrounds are intentionally simplified UI-only. The parent integrated-game captures must be audited independently.

Keyboard fixture states: F1 menu, F2 chapter, F3 HUD, F4 general settings, F12 display & controls, F5 shop page 1, B shop page 2, F6 challenge, F7 ending, F8 pause, F9 touch/desktop switch, F10 language toggle, F11 new-story confirmation, C cinematic. These are fixture-only controls, not game bindings.
