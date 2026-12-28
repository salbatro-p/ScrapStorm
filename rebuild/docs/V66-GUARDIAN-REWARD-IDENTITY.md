# Guardian core reward identity — v22.26 / code 66

Epic's Fortnite rarity and pickup-feedback documentation (https://dev.epicgames.com/documentation/fortnite/rarity-component-in-fortnite and https://dev.epicgames.com/documentation/fortnite/vfx-spawner-device-design-examples-in-fortnite) illustrates the principle of visually communicating valuable rewards and reinforcing actual player actions. Microsoft XAG 103 (https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/103) motivates a non-color shape and redundant audio/text cue. Neither design nor assets are copied.

## Implementation
A guardian drops a distinctive faceted core inside an original double-diamond cage. Ordinary salvage retains its prism and torus. Both classes use two mesh nodes/surfaces, shared immutable mesh resources across repeated drops. The guardian geometry is 160 triangles rather than 200 for the common drop. Collection radius, source position, movement, value, RNG, economy and save format remain unchanged. The actual collection event (not the defeat alone) emits a mechanical core-latch one-shot and a localized receipt; mixed pickups display the exact overall scrap total and core contribution. Original common-collect cue is retained.

## Evidence
- 34/34 guardian reward fixture checks in production Main: real defeat signal, exact amounts, shared meshes, no duplicate grants, magnet collection, both EN/AR live notices.
- 7/7 additional PCM checks in Main: non-clipping output from the actual core cue and exactly one sound/reward.
- Eight matched actual Godot WebGL render pairs (Iron City and Rust Desert, two distances, Performance/Quality). Identical draw counts, visible primitive count -40 in Performance and -120 in Quality due shadow passes. Original common drop remains visually identical. Distinct silhouette visible even at raised/distant view. These are diagnostic renders, not phone FPS.
- All three full 22-chapter automated routes retain identical chapter records.
