# V82 source-only experiment — synchronized instant-cast witness

**Not an accepted artistic revision, not a release, not a phone test.** The preceding signed v22.41/code81 APK remains untouched. This source-only change does not increment the Android package identity.

## Original defect and implementation
The exact parent `abfe96425794a46ca16a589d3ced5b7cf6e087af` resolved the camera/body cover ray and played visual and sound feedback synchronously while the procedural cast layer's initial weight was zero. The wrist rose later on the physics timeline. This experiment evaluates an explicit contact pose before emitter construction. Strike uses the existing asymmetric branched arc, Plasma the existing braced concentrated cylinder and moving compression rings. The layer restores the base before evaluating, retains locomotion and camera handoff, settles over 35 ms, and recovers with the existing envelope. Other powers retain their original timing. No artificial attack delay, damage, range, energy, cooldown, aim/cover or guard formula change.

Plasma surface contact is now tied to a real ray collision: empty-air miss produces a beam only; ordinary solid world contact produces two pops and a ring. Enemy impacts and guards retain authoritative hit results, not a fictional area hit.

Primary implementation references: [Epic Animation Notifies](https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-notifies-in-unreal-engine) (one event on motion timeline may spawn particles/sound); [Godot animation track types](https://docs.godotengine.org/en/stable/tutorials/animation/animation_track_types.html) (precise method tracks); [Godot AnimationPlayer](https://docs.godotengine.org/en/stable/classes/class_animationplayer.html) (immediate advance for synchronous evaluation). This procedural rig uses one explicit marker rather than introducing an independent timer or an authored asset event that the runtime cannot guarantee.

## Direct comparative native Godot witness (hero local space)
Controlled real main scene, developer stage 9, public HUD attack dispatch, real enemy, normal ray. Old Strike contact weight 0.0, wrist (0.344022, 0.909739, -0.001858), exactly the rest wrist. New weight .92, wrist (0.320164, 1.240289, -0.450191). Old Plasma right/left y ≈0.91; new right y 1.243201 and support y 1.218832. All immediate game actions remain synchronous. **The ~0.56m immediate wrist displacement from idle is still too abrupt for a final movement design.** An aim-ready stance or genuine authored preparation/contact action is needed before artistic acceptance, without hiding gameplay latency or invalidating guard rules.

One sampled run measured input-relative timestamps (µs, same physics frame throughout):

| power/result | pose | emitter | source audio | enemy reaction | impact audio | contact complete |
|---|---:|---:|---:|---:|---:|---:|
| Strike hit moving enemy, 32 damage | 245 | 1081 | 1642 | 1894 | 2208 | 2242 |
| Plasma hit, 74 damage and recoil | 160 | 2039 | 2539 | 2828 | 2874 | 2891 |
| Strike miss | 557 | 3247 | 3550 | — | — | 3621 |
| Plasma empty-air miss | 210 | 953 | 1083 | — | — | 1103 |
| Plasma solid world contact | 158 | 476 | 551 | — | — | 888 |
| Plasma against Silence guard, 29.6 damage | 147 | 355 | 428 | 918 | 1223 | 1246 |

These timings include local diagnostic work and are not performance benchmarks or claims of Android latency.

## QA
- New `tests/cast_contact_gate.gd`: 22/22, same public attack dispatch, target moves during live discharge, immediate pose/beam/audio, damage values + differentiated recoil, partial production guard, empty-air miss and real floor contact, mid-cast camera switch, recovery. Baseline under same witness: 18/22; rejection includes immediate pose and surface semantics.
- Exact candidate regression: TPP cast 26/26; camera 11/11; transition 12/12; player reforge 67/67; module lens cache 1251/1251; hitch 7/7; full Deep blackout 53/53; lamp 102/102; build identity 7/7; adaptive 17/17; power/developer 360/360 with real touch inputs; combat feedback 15/15. 1928/1928 across twelve gates. Isolated user-data profiles. Initial invalid invocations omitted required fixture flag/args, then reran correctly; no source modifications to pass existing tests.
- Legacy exact v22.34 commit `7b2e73b70a72074960700e66b4eda320c3cccb56` wrote four checkpoint fixtures (12/12); candidate read/resave 36/36 including unchanged original SHA, purchased entitlement, settings, balance and new-file reopening.
- Render witness `fixtures/cast_contact_visual.tscn`: actual Godot 4.8 WebGL 1280×720 framebuffer captures, same stage/camera fixture for old/new. Independent desktop software rendering, not a handset. Initial capture was rejected because Main reset its process mode and the old pose advanced during capture. Corrected fixture sets PAUSABLE after Main ready, logs weight on dispatch and framebuffer: baseline 0.0/0.0 for both; candidate .92/.92 for both. Exact first contact now shows the intended motion timing difference. No claim that visual beauty has improved. The scene, HUD and model geometry are unchanged. The prior APK and main branch remain unchanged.

Next work: coherent aim-ready idle and responsive motion, retracting support hand naturally, better original shape language and hit presentation, independent review of actual video at full speed, then appropriate free physical A13 test only after visual acceptance.
