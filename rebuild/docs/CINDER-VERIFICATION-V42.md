# Cinder Gyre — v42 candidate verification

This is an isolated QA candidate extending the accepted local v41 checkpoint.
It is not a release or a physical-device acceptance. Main and prior QA saves
remain untouched. The next arc is deliberately outside this candidate.

## Scope
- Ninth distinct sector, 132 × 116 m physical bounds; chapters 17–18.
- One new ability **Inertia Anchor**. Two actual moving deck bodies, local
  alignment and bounded hold, reverse-bank stations, occupied-deck safety.
- Gyre Keeper's defense is linked to a physical actuator; the committed piston
  lane shares its obstacle query with the effect and damage.
- Independent fifth decision (distributed cadence / motion reserve), original
  campaign choices preserved, three unique expedition discoveries.
- Original character geometry, textures, articulated animation, and nonmusical
  mechanical SFX. No borrowed movie characters, artwork, or music.
- A ninth actual scene thumbnail, English/Arabic cards, safe-area and real input.

## Failure reproduced, root cause, and correction
The native geometry gate had passed but actual WebGL boarding failed.
At the first gap, the moving body and its PhysicsServer transform were
both at (0.572117, 0, 0), not the authored (0.572117, -0.18, 10).
A downward ray found no support; the character fell below the deck.
The original failed captures are kept. The fix is to author the
AnimatableBody3D starting transform **before adding it to the tree**;
sync_to_physics remains enabled. No invisible support, teleport, or change
to the capsule was used. In the independent actual WebGL Main Expedition
gate, each camera mode completed both bridges forward and reverse, with
actual server positions, floor ray, pause behavior, and no story progression.
Hostiles were paused in that geometry-isolation fixture only. Combat and
normal campaign route are separate tests.

## Material/geometry refinement
Mobile floor uses broad plate seams, mipmaps, one opaque texture and authored
UVs; high modes retain larger albedo and quality-only normal/roughness.
The foundry furnace and six turbine faces share a single opaque atlas. It
replaces 39 decorative instances with seven quads (14 triangles). The
geometry checksum witness compares actual static transforms, shape parameters,
destructible positions, spawn/mission/enemy positions and dynamic bridge shape
transforms in all nine sectors. C/D witnesses are identical.
The performance profile uses a 512px atlas and no normal sampling; quality
uses 1024px and normal mapping. Imported images have mipmap chains.
C and D each rendered the same nine real gameplay/cinematic/UI snapshots.
The new visual content is authored and assessed, not a claim of AAA quality.

Technical references used for this implementation:
- https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html
  (opaque surfaces, cost of texture reads, batching and culling).
- https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html
  (geometry reuse, simplified representations, material sorting).
- https://developer.arm.com/-/media/Files/pdf/graphics-and-multimedia/PerformanceOptimizationAndDebugToolsForMobileGamesWithPlayCanvas.pdf
  (mipmaps, texture size and cache pressure; not device-specific proof).
- https://developer.arm.com/-/media/Arm%20Developer%20Community/PDF/Unity/RealTime3dArtBestPractices_Materials.pdf
  (limit mobile texture sampling; adapt principle to Godot, not Unity code).

## Local gates (working candidate, exact package rerun follows)
- Native world: 51/51; actual walk 93.70 m, same collision and support, texture
  and UV/mipmap/profile checks. Campaign state: successor 198/198.
- Preserved v41 campaign assertion: 175/176, sole old count=16 assertion fails
  because the explicit scope is now 18. Original retained as a separate test;
  the successor additionally verifies both actual crossing events and fifth
  decision requirements. No other old expectations removed.
- Cinder arrival: 17/17; natural TPP handoff delta 0.02444 m, 81 samples per
  perspective no obstruction; reduced motion and save unchanged. One initial
  invalid fixture used Continue before expedition; raw failed log retained,
  correct challenge-menu navigation passed.
- Safe area: 6,876/6,876 simulated layout/hit checks, including A13 projected
  navigation/cutout, EN/AR. Cinder UI 4,970/4,970 including 9 actual textures,
  real touch events and locked card spoiler prevention.
- Thumbnail conservative contrast: 36 measurements pass. Not Android native
  accessibility certification.
- Real WebGL visual stages C and D 9/9 zero engine/page errors. Actual ninth
  expedition menu, locked/unlocked and EN/AR, real launch/return 5/5.

## Evidence distinction
Local software-rendering timings are not a hardware phone benchmark. The
dedicated free Samsung physical gate is separate and targets its exact earlier
APK; no result automatically transfers to this package. Human gameplay,
physical Android long-run frame stability and owner artistic review remain
required. See separate raw logs and captures in the evidence archive.

### Matched static renderer comparison (C-D-D-C)
Each version: 6 camera legs, 204 frame samples on SwiftShader/WebGL, same
camera and viewport conditions. Means of per-leg statistics, not pooled
percentiles: primitives 7,252.7 → 6,798.7; draw calls 30.7 → 31.7;
p95 146.389 → 120.094 ms; p50 63.287 → 66.522 ms; p99/max
198.357 → 225.152 ms; >100ms frames per leg 5.167 → 3.667. Reported video
memory 22.71 → 23.76 MB. Thus D improves static art and geometry cost,
with mixed timing, and cannot be declared a general speedup.
A long actual movement comparison follows before the final decision.

### Long actual Main movement C-D-D-C
Two warm-up traversals, then six normal movement legs per perspective;
geometry isolation disables hostiles only in this fixture. Measured local
software-rendered frames; no Android GPU attribution. Summarized means
of two matched per-leg profile runs, >100 ms fraction pooled within mode.

- FPP: samples 745 / 750, walk 175.792m / 176.385m per run; p50 93.668→92.912ms, p95 122.887→120.47ms, p99 182.26→176.702ms; >100ms fraction 0.2711→0.2427; primitives p95 58572→58118, draw calls p95 224→225.
- TPP: samples 743 / 749, walk 175.38m / 175.603m per run; p50 94.028→92.982ms, p95 116.73→113.912ms, p99 172.635→176.762ms; >100ms fraction 0.2328→0.2417; primitives p95 66241→65788, draw calls p95 231→232.

D is a candidate art refinement, not a certified performance improvement;
physical acceptance must be independently measured.
