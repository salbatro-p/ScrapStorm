# SCRAPSTORM — The Last Spark / character art and animation handoff

## Direction — revised art pass 2

Original authored, worn industrial starship style:
- **Saqr**: pale glazed ceramic and bronze, spark core, engraved eleven tally marks, fractured finish, articulated service robot with torn maintenance mantle.
- **Nora**: adult secondary ship technician, olive/khaki workwear and utility scarf, copper/blue maintenance insignia, utility pouch, raised goggles, sculpted hair, defined eyes, relaxed asymmetrical arm pose. Her model does not drive a child-promise story.
- **Zez / patrol**: turquoise service manipulator and broader red security vanes, physically distinct silhouettes.
- **Erased**: damaged, exposed half optic and mismatched broken mask, cable bundles, fractured exoskeleton.
- **Rail Maw**: low quadruped rail creature with actual hinged jaw, cable tail, exposed reversed knee actuators and dorsal armor.
- **Rust Lock**: a separate foundry helmet with single heat visor and physical furnace bars; cast-boiler chest and heavy layered gauntlets, slag ridges and stacks.
- **Silent Lock**: narrow funerary porcelain faceplate, single cold optic, visible negative-space rib arcs around thin central resonator, pale tuning vanes and lengthened hand links.
- **Zero**: ancient distorted attempt, one exposed orbital lens, asymmetrical missing shoulder wing, broken ivory plate and exposed rib/cable assembly; old attempt ledger.
- **Captain**: continuous scanning aperture, angular gold command keel and rank gorget, elongated rank crystal and independent split draped officer coat, differentiated from Zero.

V2 is not a palette recolor: different mesh structures and animations distinguish the bosses, and Nora's facial/garment geometry and neutral pose were re-authored. Some thematic skeletal similarity is deliberate for connected attempts in Saqr's history. The art is industrial stylized; not a claim of photorealism or AAA.

All ten final GLBs contain actual triangulated meshes, UV, normals, COLOR_0 and PBR properties. Geometry, tint design, generated paint grain and rigid animation clips are original authored production for ScrapStorm; no third-party models, protected music, proprietary art or copied textures included.

## Measured final geometry

| File | Role | Bound height | Triangles | Mesh nodes | Material surfaces |
|---|---|---:|---:|---:|---:|
| hero.glb | Saqr / Attempt 12 | 1.805 m | 27,064 | 15 | 39 |
| nora.glb | Secondary ship technician | 1.676 m | 25,990 | 15 | 27 |
| zez.glb | Service companion drone | 0.705 m | 7,344 | 4 | 11 |
| patrol.glb | Security sentry | 1.072 m | 6,424 | 4 | 8 |
| erased.glb | Corrupted duplicate | 2.078 m | 25,086 | 15 | 39 |
| beast.glb | Rail Maw | 1.276 m | 14,672 | 16 | 22 |
| rust.glb | Rust Lock | 2.878 m | 28,972 | 15 | 28 |
| silence.glb | Silent Lock | 2.512 m | 19,928 | 15 | 39 |
| zero.glb | Attempt Zero | 3.104 m | 29,028 | 15 | 31 |
| captain.glb | Captain | 3.334 m | 23,804 | 15 | 30 |

The glTF root uses meters, ground-level origin, Y up, and **forward -Z**. Drone core rests about 7–11 mm above ground (hover should be gameplay motion). Each GLB self-contained; Godot importer may extract embedded image sidecars and generate LOD. Imported visuals should be matched to collision sizes, not the reverse. Visual scenes do not supply gameplay colliders.

Every GLB exports Idle, Walk, Attack, Stagger, Death. V2 changes the motion character: foundry two-arm heavyweight swing, silent arms-out strike, unstable broken attempts, captain sweeping gesture, human radio reach. Animations are in-place, root movement external; no skin-weighted deformation or ragdoll. Humanoid pivots Torso, Head, Arm.L/R, Forearm.L/R, Hand.L/R, Leg.L/R, Shin.L/R, Foot.L/R are named in glTF, Godot may sanitize punctuation. Imported AnimationPlayer provides clips. Set Idle/Walk loop mode, others one-shot.

Pieces sharing a moving joint are combined into one mesh (e.g. hero 15 nodes rather than 163). Material grouping uses actual vertex tints plus shared small procedural grain maps. Emissive groups separate. Intended for low concurrent boss counts and mobile Compatibility renderer; no on-phone GPU budget claims.

## Acceptance, actually executed

1. Blender 4.3.2 real GLB export. Initial v1 render caught glTF NLA optimization that omitted static translation on animated empties. Corrected producer preserves authored static rest pivots in glTF JSON for all joints without changing geometry or samplers. V2 includes intentional static rest rotations as well. All ten regenerated.
2. Independent binary structural validation checked GLB header/chunks, mesh indices, finite vertex data, normals, UVs, COLOR_0, actual hierarchical XYZ bounds, all clip channels and dynamic translation start transforms. All ten passed. Exact sizes, hashes and metrics in character-metrics.json.
3. Isolated **Godot 4.8 Compatibility** import and runtime instantiation of the final ten GLBs: valid actor bounds, one AnimationPlayer per actor, all named clips, actual torso rotation change at Attack; switch to Idle. **Zero gate failures**. Clean logs character-import.log and character-runtime-gate.log.
4. Actual Blender Cycles renders of the reimported final GLBs. Visual review from matched normalized portraits and close-ups. V1 retained in character-render-v1/ and prior metrics. The actual before/after roster and material close-ups are character-roster-before-after.png and character-roster-closeup.png. Individual renders character-render/*.png; current contact sheet character-roster-contact.png.

## Reproduction

From the rebuild directory:

    blender -b --factory-startup -t 6 --python tools/characters/build_characters.py
    python tools/characters/validate_characters.py
    SCRAP_CLOSEUPS=1 blender -b --factory-startup -t 6 --python tools/characters/render_characters.py
    python tools/characters/create_contact_sheet.py

SCRAP_ACTORS=hero,nora selectively rebuilds named assets; SCRAP_CHARACTER_OUT=/absolute/path permits scratch output, SCRAP_CHARACTER_METRICS transfers validation destination and SCRAP_RENDER_OUT selects render folder. Use Godot isolated QA project containing copies of all GLBs in assets/ and copied tools/characters/validate_runtime.gd at its root. Run headless import, then Godot headless script. No original game save touched.

## Limits / future art gates

The roster is real original stylized mesh production, not hand-sculpted cinematic AA/AAA certification. Rigid modular articulation suited to industrial robots; human Nora would need skin-weighted cloth deformation and facial/speech motion if staging extended close dialogue. No physical Android playtest, GPU frame-time, skin blend shape, lip-sync, cloth simulation or full gameplay-collision acceptance is claimed by this asset gate. Detailed shader/texture response is limited to procedural grain, color, metallic/roughness and emission; not scanned materials. Actual integrated gameplay testing and device profiling remain decisive.
