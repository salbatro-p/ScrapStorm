# V90 — native five-digit hand, compatible profiles and isolated viewmodel light

**Decision: research checkpoint only; not an accepted visual replacement or release.** Parent V89 d5b197867761a970b3d17c16bb87e1b685811f21. Separate experimental Godot copies; main and runtime assets unchanged. No APK or Samsung run.

## Research and application
- [Blender Studio Charge production](https://studio.blender.org/projects/charge/production-log/191/): articulate the functional anatomy behind the casing.
- [Epic MetaHuman skin weights](https://dev.epicgames.com/documentation/metahuman/skin-weights) and [body rig editing](https://dev.epicgames.com/documentation/metahuman/metahuman-stylized-character-body-rig-editing): retain native anatomical influences and validate posed deformation rather than just rest silhouettes.
- Used the exact CC0 MakeHuman source inputs in the V87 manifest, hash-verified. Replaced the original rigid three-finger-plus-thumb right-hand structure with a continuous five-digit lining (1,669 vertices, 3,316 triangles, 16 joints; 20 wrist opening boundary edges under the cuff, no nonmanifold edges). Five clips and rotation tracks preserved; rest positions and required translations retargeted. 45 actual sampled poses: p99 edge ratio 1.206, worst edge 2.389; deformation is not perfect.

## Iteration and actual measurements
A's rigid panels intersected skin in 20/56 sampled poses. B2's narrower swept-envelope panels cleared 56/56 but were visually sparse; broader E cleared 47/56. Hybrid retains 12 wider and two narrow panels. Independent final holdout (23 samples per clip plus rest): **116/116** with zero measured skin-self, skin-panel and panel-panel BVH overlap candidates. This is sampled geometric overlap, not exhaustive runtime contact. C's layered shell z-fought: rejected. F uses a connected authored shell and native skin; 65,088 root triangles, zero boundary/nonmanifold edges. Actual studio and game renders still look generic and stiff. Left hand and TPP body not remodeled here.

## Runtime compatibility and illumination
A previous hardcoded 11-mesh profile check rejected the new rig. Matching compact material profile preserves actual mesh paths, bones, binds, poses, clips and geometry: 281 serialized checks; 4,792,792 to 2,302,756 bytes, not a mobile FPS result. The isolated patch preflights both profiles before mutation; 22/22 runtime checks including live Pulse time, rejecting mismatched mesh sets and recovering. Final F targeted player, TPP, cast contact, ready cast, darkness and lamp gates total 313/313. H separately reran darkness 73/73 and lamp 102/102. No complete regression claimed.

Real WebGL F ran seven captured stages including return to FPP, one idle hand and support during Plasma/Shield. Original and D captured five stages but timed out before TPP. F's overexposed forearm was rejected. G separates world lights from viewmodel fill, H adjusts camera-local fill position/energy. Fixed casing sample clipped in 100% of pixels in F versus 0% in G and H (any RGB channel >0.99). H recovers some hand brightness relative to G while the sampled world band is pixel-exact unchanged. The fixture has browser audio/pointer-lock warnings; visual evidence only. The comparison image is locally retained pending Library space; hashes and exact measurements are recorded without publishing private reference images.

## Next gate
Improve a genuinely cohesive, imposing right/left/TPP sculpture and relaxed, natural poses before accepting art. The current geometry is expensive, and unchanged material geometry is not proof of mobile optimization. Keep last known playable source and candidate separate. Run actual full regression and a free physical A13 gate only after visual and functional readiness. Last confirmed physical evidence remains prior V22.40, not V90.

See [measurements](evidence-v90/measurements.json), isolated runtime patches in the same folder, and reproducible scripts in `tools/characters/saqr_v90_*.py`. No binary assets or private image pixels are included in this source checkpoint.
