# Transient effects resource reuse — v22.27/code67
Epic's Niagara scalability guide (https://dev.epicgames.com/documentation/unreal-engine/scalability-and-best-practices-for-niagara?lang=en-US) emphasizes reusing/pooling effects rather than duplicating equivalent resources. Godot's MeshInstance3D documentation (https://docs.godotengine.org/en/4.4/classes/class_meshinstance3d.html) describes instancing a single Mesh resource in many places. We apply the resource-reuse principle without changing the engine, gameplay, or art direction.

## Implementation
Lazy immutable Torus/Sphere resources for rings and bursts. Common debris uses one unit BoxMesh scaled to the exact existing collider dimensions. Existing local positions, materials, physics, RNG, tween timing, limits and cleanup remain unchanged. A separate audio-priority change ensures a guardian-core pickup cannot evict a higher-priority enemy warning in a saturated eight-voice mixer.

## Evidence
42 spawned mesh instances (15 rings, 15 bursts, 12 fragments) use 3 resources versus 42. The effect geometry check compares 42 transformed meshes; ring and sphere coordinates are equal to 1e-5m precision, fragment coordinate difference at most 0.00005m due to primitive/transform floating precision. Collision dimensions, body position, velocity, angular velocity and mass equal in the paired fixture.
176 isolated rounds per variant, eight alternating process pairs, local median creation 1902 -> 1434 microseconds, p95 2802 -> 1887; forced mesh access median 11780.5 -> 9052.5 us. Timings are CPU-side local diagnostics, not FPS or GPU/Android timing.
Eight matched actual Godot WebGL effect-render pairs (Iron City/Rust Desert, two angles, Performance/Quality): draw count and rendered primitives identical in all; maximum RGB error 2/255; zero pixels with channel error >3. Real engine geometry in diagnostic poses; no physical-device performance inference.
62/62 reuse/cleanup gate, 4/4 audio-priority gate. Initial test used strict float32 mass equality and was corrected to approximate numeric comparison; exact paired physics data matches baseline. Full course progress and save format unchanged.
