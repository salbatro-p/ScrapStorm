# v22.14 / code54 — Meridian archival material, landmark and optic resource reuse

The actual renderer revealed the prior Meridian floor was dark, the distance field fairly uniform, and optical endpoint cores simple triangular volumes. The art pass targets a more intentional archive identity with original materials and an accessible route. This is incremental art polish, not an AAA certification.

### A/B/C and final render
A original new porcelain material (512x512 albedo, height-derived normal and roughness) was rejected after actual Godot WebGL frames: dark grid at grazing angles created dotted aliasing, and prototype suspended frame supports looked disconnected. B softened seams and tied supports to the real roof rib, but distant dotted pattern remained. C reduced tiling frequency from 31x28 to 15.5x14, softened seams, restored mineral glaze, and added a faceted optic cartridge. Performance uses one opaque albedo fetch and no normal map. Quality uses the matching normal/roughness and anisotropic mip filtering. Same 512 texture footprint as predecessor. The old material files and archives remain preserved, not overwritten.
 
The original Meridian Archive Lens is a static elevated architectural projection frame with real connected roof supports, 272 triangles (mobile) or 608 (lazy cached quality) and one opaque draw surface. The lens has no colliders, realtime lights, extra animation loop, or shadows; entirely above gameplay. The optional quality mesh is first generated only when selected; existing resources are reused on profile switch.

Optical cartridges retain original exact triangular envelopes, rotor/node positions, orientation, output socket direction, labels and gameplay materials; beveled facets add readable glints without another draw call. The real powered solution remains visible. The 18-major segment ring keeps the same silhouette, with 5 instead of 6 cross-section segments in Performance; quality/balanced retain 6. Shared immutable ring, core, pointer, socket, outline and beam meshes replace repeated unique allocations.

### Actual measured production comparison
- Baseline normal prism system: 52 nodes/surfaces, 39 unique mesh objects, 3256 unique triangles, 3544 instance triangles. Candidate: same 52 nodes/surfaces, 9 unique meshes, 644 unique triangles, 3216 instance triangles.
- Battle: same 68 nodes/surfaces and 56 visible; unique meshes 54→9, unique triangles 4628→644, instances 4928→4464. Every measured local transform and visibility bit identical in both cases. Native setup median in the matched 20-run probe 696→472 µs normal; 1132→537 µs battle. These are local CPU measurements, not mobile FPS.
- All 56 colliders and start/objective/enemy positions and map bounds yield identical actual structure SHA-256 8835dd37435227640c41495f09926c0436d52f46241002c138e3d6de605bec06. No collision weakening or new paths.
- The final production scene's 14 actual rendered fixture frames passed with zero browser/renderer errors. Last 2 frames intentionally show the solved optical route using normal prism rotations in actual engine. Diagnostic cameras are not human gameplay. Prototype A20/B20/C24 actual frames and final14 preserved. Across six matched camera angles in each profile, final scene adds one draw (one opaque lens), with at most 1.59% more primitives in Performance and 0.85% in Quality; some Performance poses render fewer primitives. This is a renderer count, *not* an FPS verdict. Quality software frame timings fluctuated and do not justify a mobile performance claim.

### Verified native scope
Meridian art resource gate 3753/3753, including finite nondegenerate triangles/normals, real old envelopes, surface counts, exact world footprint, lazy quality buffer and real ongoing turn surviving profile change. Existing actual world44/44, prism54/54, campaign43/43, Cartographer30/30, safe-area5980/5980 and expedition37/37 all passed. Additional release regression and full campaign acceptance are separate.
 
Authored source generator in tools/environment/build_meridian_porcelain.py; no external artwork, music or commercial assets used in this pass. Physical Samsung free-tier results remain separate.
