# ScrapStorm — V86 Saqr digit, silhouette and material study (31 Dec 2026)

**Source-only isolated candidate; artwork REJECTED for adoption.** No APK, no
physical phone measurements, no main change, no replacement of the V84 playable
assets. Parent exact V85 commit ef1418681c11abebdfb4a6e4c0010df01ac0b02e /
tree 25c6a0f50b8f413e03c825b8cc4ad93df2e95aa5 recovered from GitHub.

## Research to implementation
- [Blender Studio, production-ready modeling](https://studio.blender.org/tools/artist-guide/asset-creation/modeling)
  separates approved shape design, movable pieces, manufacturable shell and
  cleanup. We replaced the round black visor and long neck with an original
  falcon-inspired monocoque, distinct angular optical inserts, chin guards and
  connected collar. Then we removed overlapping chest/belt decorations that
  visibly drew through one another. Broad shoulder/forearm form and a longer
  boot toe were changed. The silhouette is still too mannequin-like.
- [Apex Legends artists, material definition workflow](https://www.adobe.com/products/substance3d/magazine/apex-legends-texturing-battle-royale-phenomenon-2019.html)
  and [Square Enix, FFVII remake PBR workflow](https://www.adobe.com/products/substance3d/magazine/square-enixs-final-fantasy-vii-substance-helps-remaking-a-classic.html)
  describe material separation, high-res baking, texture masks. We authored
  four original periodic procedural 512x512 material swatches with independent
  albedo, tangent-normal, roughness, metallic. No directional illumination in
  base albedo. UV density derived from medians of actual metric triangle-edge
  ratios. Supplemental textures are not themselves a high-poly-to-low-poly
  sculpt bake: that is still pending. Current pipeline uses existing source
  geometry and deterministic micro-relief.
- [Gears Tactics texture library and armor layers](https://www.adobe.com/products/substance3d/magazine/destroyed-beauty-texturing-gears-tactics-with-splash-damage.html):
  apply coherent, role-specific materials rather than a single uniform paint.
  V86B's fully metallic blue surface was too dark in actual gameplay. V86C
  powder-coat layer was too spotty in studio. V86D softened and reduced
  exposed-metal subpixel coverage (mean 0.03076 at 16,384 sampled points);
  same source geometry, improved readability, still not an art pass.
- [Blender Studio design sculpting](https://studio.blender.org/training/realistic-human-research/design-sculpting/):
  proportions and primary shapes before finer details. Next must use true
  anatomical understructure/continuous form, then redesigned original armor
  on that form; stop the repeated tube-and-plate approach. The image concept
  generator hit a usage limit, so the actual model study was authored from
  code and examined in Blender/Godot rather than claiming an unavailable
  rendered concept.

## Actual missing-digit bug and animation compatibility
The old **right** FPP GLB had only three finger groups plus a thumb; the left
support model has four plus thumb. The isolated new right model has four
independent finger groups and opposing thumb, each finger with Base, Tip,
and Distal joints and its own actual mesh. Finger lengths/spacing vary
anatomically, and the curved forearm sectors are genuinely resampled and
smoothed (not just normal-map effects). New right-hand five clip names
preserved, total triangles 19,776 -> 33,640 in final B geometry. Original
3-finger and new 4-finger + thumb models both pass sampled interdigit
triangle-pair test (55/55 distinct-digit poses each), which does **not**
establish arbitrary dynamic or wrist/palm clearance. More quality work is
needed on the thumb, curling, contact, shoulder shape and TPP/FPP proportions.

Found a separate real runtime issue: old live profile swap hardcoded 11
rigid mesh owners. The new asset has 17 and initially fails the real Player
reforge gate (66/67). Replaced fixed count in a temporary QA project with
exact live/reference mesh-set size, relative paths and pre-existing AABB checks;
reject extras or unmatched paths before primary meshes are swapped. The new
profile-specific test proves 17 owners, 12 digit pivots, five actual clips,
both graphics profile transitions preserving live joint identity and clip time,
rejection of an extra live mesh without replacing primary meshes and subsequent
recovery. 36/36. Old hand with the same patch still passes 67/67. Patch stored
as an isolated research artifact, not applied to production.

## Geometry and material evaluation
- V86B body: 76,668 triangles (V84 26,896; V85 83,048). Exact existing 6
  motion clips / 66 channels including StrideRun restored, original node
  contract retained, packed candidate passed original 358 rig/geometry
  checks. D body material patch preserves positions/normals/indices and
  original binary prefix, 141 exact checks; hand D 120 exact checks, same
  nodes and animation JSON. Altered only UV/color references and material
  slots. Three material classes actually applied; standalone bronze swatch
  validated but not assigned separately by existing grouped factory materials.
- Four D swatches: 65,536 sampled material evaluations with periodic,
  deterministic normalized normals; 16 actual raster maps produced (each
  512x512). This is math and asset QA, not proof of aesthetic quality.
- Real engine: identical Chapter 9 quality fixture, 7 actual framebuffer
  captures per version (base/B/D), plus matched studio. No generated image
  substitutions, no visual assertions from headless tests. The original
  pure-metal B variant was rejected after looking black. Same fixed screen
  leg ROI mean luma B .0885 -> D .1350; fraction <.05 B .6385 -> D .1551.
  Same fixed crop can contain minor background; not a whole-model mask.
  D still looks flat and bright gauntlet/armor needs design and light
  refinement. Real in-game result not AAA or accepted.
- D exact final native targeted gates: 67 Player reforge +36 new profile
  contract +73 deep blackout +102 lamp +26 TPP cast +22 contact +23 ready cast =
  349/349. Not full V84 regression and not mobile performance. The mobile
  shape/pose switch used an isolated packed non-PBR candidate; no claim of
  PBR-equivalent mobile appearance/performance. No saves or physical device
  altered.

## Evidence and reproduction
[Engine comparisons](evidence-v86/engine-comparison.jpg) ·
[Actual studio hero](evidence-v86/studio-hero-comparison.jpg) ·
[Actual studio hand](evidence-v86/studio-hand-comparison.jpg) ·
[Exact measurements and image/GLB SHA-256](V86-HERO-DIGIT-MATERIAL-MEASUREMENTS.json).

Run in a **temporary** output tree. Build baseline parent V84 hero, run
build_saqr_v86b_concept.py with SCRAP_CHARACTER_OUT isolated; use
transfer_saqr_v85_motion.py to copy actual pre-existing clips. Build
build_saqr_v86b_five_digit.py with SCRAP_GAUNTLET_OUT isolated. Generate maps:
`node /absolute/path/saqr_material_tiles_v86d.mjs /tmp/isolated/maps-d 512`.
Run apply_saqr_v86_materials.py with source, separate output and maps-d.
Use pack_gauntlet_mobile.py on the non-PBR geometry to generate candidate
mobile geometry; audit_saqr_v86_digits.py in Blender on actual exported GLB.
Apply the profile patch only to an isolated copy of game and copy the test
gauntlet_v86_profile_contract.gd into its tests folder. For render replay
use render_saqr_v85_review.py and render_gauntlet.py; real WebGL use existing
saqr_v85_visual.tscn and original cast_contact_capture.cjs with official
Godot 4.8 non-threaded web debug template and Chrome current. Export QA only,
leave original game and saves untouched. No phone test before genuine beauty
and performance candidates are ready.
