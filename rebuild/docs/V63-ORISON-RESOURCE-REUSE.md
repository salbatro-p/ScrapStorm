# V63 — Orison cold asset selection and immutable primitive reuse
The previous lobby created the full listening-array GLB unconditionally, then replaced it with its mobile asset in Performance mode. It also allocated independent BoxMesh, CylinderMesh and TorusMesh resources even for identical authored dimensions. The new World supplies the render preference before the node enters the tree, and the receiver scene reuses immutable, shape-keyed primitive mesh resources. Every actual transform, material, collision shape, animated door, and game state remains independent. Quality can still swap to the high asset, with the same physical collision body.

Primary developer guidance: Godot's [Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html) and [Resource class](https://docs.godotengine.org/en/stable/classes/class_resource.html) explain shared data and reference lifetimes. Epic's [Referencing Assets](https://dev.epicgames.com/documentation/unreal-engine/referencing-assets-in-unreal-engine) and [Great Hitch Hunt](https://dev.epicgames.com/community/learning/tutorials/6XW8/unreal-engine-the-great-hitch-hunt-tracking-down-every-frame-drop) illustrate avoiding unnecessary asset loading and measuring actual stalls. This change is local resource selection/reuse, not an async-loading or GPU-shader-compilation claim.

## Exact local evidence
60 alternating cold process builds, ten each baseline/candidate per profile/scenario. Actual node-added events proved Performance loads full+mobile before, mobile only now; Quality remains full only; Chapter 22 final chamber never loads the lobby dish. SHA-256 of every generated primitive surface array, transform, material class/visibility, and collision shape bounds/transforms/order matched across all samples. Build report identical.

| Scenario | Unique immutable primitive resources | Primitive nodes | Median CPU world build before / after |
|---|---:|---:|---:|
| Orison Performance | 364→61 | 364 | 24.611→18.512 ms |
| Orison Quality | 364→61 | 364 | 19.345→17.154 ms |
| Final chamber | 89→31 | 89 | 7.213→6.788 ms |

These are headless local CPU measurements, not first visible frame or physical Android FPS. In 8 pairs of actual Godot WebGL renders across lobby, dish, receiver and final chamber, all RGB pixels were exactly identical (max delta 0), with identical draw calls and submitted primitives. New 12/12 native cold-resource gate, 154/154 native invocations with no engine error, three complete 22-chapter routes, chapter records exact vs v62.

## Physical scope
Older code33 Samsung A13 test passed 333 checks and six FPS windows >30, while first rendered sector took 12.795 seconds and two windows contained >600ms stalls. Exact code62/v22.22 was separately verified on real Samsung A13: 122/122 Orison receiver, FPP 49.52 FPS, TPP 49.97 FPS, p95 23.78/25.03 ms, zero frames over100ms in those windows, HP100 and actual crossing. Matrix ID matrix-11tsy8b0sr6ml. Code63 v22.23 is not that tested APK. The final code63 app upload was delayed by mandatory approval until after the user-agreed work window; no new matrix launched. Do not claim physical acceptance for this candidate.
