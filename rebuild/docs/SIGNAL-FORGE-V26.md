# Signal Forge 20.6 — QA candidate
## Scope
Original, separate candidate; existing campaign, story checkpoints, enemy HP, loot economy, collision geometry, touch safety and Android orientation unchanged except the deferred physics-state correction below. No main merge or production claim.
- A fixed 12-slot effect compositor submits one generated mesh surface per arc/wave. At saturation, high-priority arc evicts the oldest lower-priority wave. An expired effect releases its mesh/override; the nodes are reused. Arc vertex counts: 924 balanced, 666 performance. These are CPU geometry counts, not device performance.
- Five abilities have distinct ground silhouettes and motion: outward pulse, inward magnetic spiral, hexagonal shield expansion, time dial, jagged meteor shockfront. A reusable magnetic tether tracks a real rigid body; the shield lattice tracks remaining charge and flashes on actual damage. First-person shield backfaces are dimmed.
- Reticle confirms actual HP/durability loss; guard resistance uses brackets, direct damage an X, destruction a different double-ended mark (not color alone). Idle reticle stops processing.
- Visual confirmation uses actual Godot WebGL fixtures, fixed camera and frozen shader phase. These are not Android screenshots or gameplay proof.

## Failures found and corrected
1. v25 Medium Phone ARM API34 virtual: actual landscape 2400×1080, Godot viewport 1600×720, three safe touches delivered; engine entered play at 20,542ms. Godot native print truncated the large frame JSON and the instrumentation re-logged its own malformed records (shared PID). The runner falsely retained the chapter frame. v26 splits native debug records into base64 UTF-8 chunks of 240 characters with event ordering. Decoder accepts the Godot tag only, bounds assembly, rejects partial/duplicate-conflicting records and never logs malformed payloads. No game mechanics change. 76/76 JVM decoder checks, including long Arabic JSON. Native retest matrix-ou0h0d2zkwb8a pending at packaging.
2. Actual WebGL combat found body_test_motion on a body removed from physics space when an enemy downed Saqr from inside its own callback. Reproduced on untouched v25 using a fixture with low initial health and a real enemy attack; several engine errors. v26 defers world process-mode change to a safe boundary and checks the live-sector instance ID before application. 6/6 conditions, same 110 ticks to death and zero engine errors, actual retry/briefing restores grounded play. Engine log, not assertion totals alone, distinguishes fixed and baseline.
3. During the first WebGL route, the test player died because the scripted route spent too long near enemies. This is recorded as a rejected run, not disguised as an all-clear.

## Research and application
- [Godot MultiMesh](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html): reuse/batch rather than spawn unbounded visual objects.
- [Godot 3D particles](https://docs.godotengine.org/en/stable/tutorials/3d/particles/index.html): distinct particle/visual effect design, reusable systems.
- [Epic Niagara scalability and best practices](https://dev.epicgames.com/documentation/unreal-engine/scalability-and-best-practices-for-niagara?lang=en-US): effect budgets and priorities. Applied as fixed pool, priority and two arc geometry budgets, not as Unreal code.
- [Godot performance guidance](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html): bounded transparency and reduced render submissions. No estimate replaces physical measurements.

## Local gates
All 22 separate local scripts completed their assertions (persistence deliberately injects a failed copy and expects the logged error). Three additional exact checks: real actor material identities 9 GLBs / 215 surface references / 22 resources; 32/32 transient VFX; 15/15 combat confirmation; 6/6 downed; 11/11 persistent effects. Previous 738 core assertions, 6796 safe-HUD, 11 system-back, 18 persistence, 320 enemy and 11490 UI checks rerun. See raw logs in QA evidence.
The physical Galaxy A13 gate is still open; virtual device timing is not a physical device result. Free physical quota limits the next run. No AAA certification.
