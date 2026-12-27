# ScrapStorm / The Last Spark — Enemy encounters and verification

Implementation: `gameplay/enemy.gd`, `gameplay/enemy_catalog.gd`.
Original character GLB scenes delivered by the character production pass are
loaded directly from `assets/characters/{kind}.glb`. Fallback geometry is only
for isolated development; the actual-art gate refuses fallback.

## Combat and identity

All enemies are CharacterBody3D actors, with physical capsule (environment
layer 1, player 2, enemy 4; enemy mask 1|2|4). Actual attacks require range,
same-floor and fresh line-of-sight; movement/crowds use real collision rather
than translation shortcuts. Every attack has a finite windup, lock, active
phase, recovery, and cooldown. The locked point/direction never homes during
the tell. A normal enemy has a 1.0-second spawn grace and bosses 1.1 seconds.
A player who becomes inactive releases pending attacks. Dead actors leave the
enemy and attack-lock groups immediately, stop collision/AI, award scrap exactly
once, then play their authored death motion and clean up. No invulnerability
gate makes a boss arbitrarily immortal.

| Kind | Normal HP | Scrap | Signature |
|---|---:|---:|---|
| Surveyor (patrol) | 30 | 8 | Floating visual scout circles at range; cyan fixed-area pulse, 0.82s tell |
| The Erased | 46 | 12 | Wavering pursuit, directional melee, rear dodge, 0.62s tell |
| Scrap Hound | 76 | 19 | Orange lane/endpoint charge, close attack fallback, 0.98s charge tell |
| Rust | 305 | 52 | Slow copper frontal bulwark, radial shock in phase I, charge in later phases |
| Silence | 322 | 58 | Cyan memory barrier, ranged locked pulse and close radial shock |
| Zero | 390 | 75 | Committed duelist, phase II charge and short learned frontal counter guard |
| Captain | 495 | 110 | Long-range pulse, phase II–III mixed shock/charge, distinct amber tell |

Boss HP tuned from the original rebuild's 175/185/225/285 to
305/322/390/495 (~1.73–1.74×) after actual combat QA exposed very short fights.
Normal enemies are unchanged. Boss phases at 56% and 23% integrity have
a visible non-damaging 0.85s transition. Later phases shorten only the gap
between attacks to 88%/82%; phase III tell is 96% of baseline, preserves
reaction windows. Damage and difficulty scaling remain bounded.

### Distinct readable defense
* **Silence:** a faint cyan 3D shell and bands in spawning, seek, windup,
  active states. 40% incoming damage, full during recovery, stagger and
  phase shift. Barrier flashes when a hit is absorbed; no immunity.
* **Rust:** copper hexagonal shield in front, 65% incoming *frontal* damage;
  flank/rear, recovery, active shock and stagger expose full damage. The
  existing damage impulse direction identifies frontal hits; absent/invalid
  direction takes full damage instead of guessing.
* **Zero:** phase II/III learns from three same-direction frontal hits within
  a sliding 1.8s local window. Original hits are all accepted. Violet crossed
  braces warn; after recovery, a minimum 0.32s anticipation precedes a brief
  0.52s frontal counter-guard (55% received damage), side/rear bypass.
  No automatic counter-hit, no reflection, no immunity and 2.6s re-arm.
  Phase shift or explicit stagger cancels prediction. It observes direction,
  not ability identity (the public damage API does not carry a skill name).

Public API: `configure(kind,player,difficulty)`, `take_damage(amount,impulse)`,
`stagger(seconds)`, `apply_slow(seconds,factor=0.45)`, `defeated(enemy,scrap)`.
Public status: `health`, `max_health`, `display_name`, `kind`, `is_boss`,
`phase`, `state`, `attack_style`, `guarded`, `last_damage_applied`,
`guard_status`, `slow_remaining`, `slow_factor`, `visual_source`.
Guard status keys are stable for localization: `memory_barrier`,
`frontal_bulwark`, `counter_warning`, `counter_guard`, `exposed`,
or empty for actors without guard.

### Art/runtime synchronization and budget

Native assets supply five clips: Idle, Walk, Attack, Stagger, Death. Authored
Attack apex at 50% is synchronized to the actual damage-commit frame.
Windup/active/recovery interpolate the relevant portions of the clip, rather
than letting a free-running animation accidentally strike early. The local
Chronometer reduces locomotion, attack, cooldown and animation clocks;
duration uses real physics seconds, doesn't change gravity, collision, player
or Engine.time_scale, and doesn't compound. Visible cyan ring indicates slow.

Ground tells are physically meaningful: exact directional cone for melee
(acos(0.60) half-angle), lane width equals charge contact reach (radius + 0.2m),
maximum lane length equals active duration × dash speed, and fixed-target
radius for pulses. Radial shock uses the actual hit radius. Shared immutable
tell geometry, visible state-specific meshes only, per-actor material
feedback, staggered short steering rays and cached steering-only LOS reduce
overhead. Damage always performs fresh LOS. Only two normal attacks may be
locked simultaneously for a target, plus at most one boss; cooldown lets
others take turns, rather than all delivering a synchronized impossible burst.
Imported idle animation evaluation pauses beyond encounter distance while
static silhouette remains visible.

Navigation is local steering and physical avoidance, not a full global
navigation-mesh proof for arbitrarily complex mazes. The tested authored
sectors have clear accessible encounter courts.

## Verification (Godot 4.8 stable, Linux, Compatibility project)

Final tests were run in a fresh *copied* project and separate save/audio
profile; exact source and GLB hashes are in
`tests/enemy_qa_source_hashes.txt`. All three commands exited 0 and displayed
no SCRIPT/ERROR/WARNING lines after allowing audio teardown to drain in real
time. The last rule is needed because fixed physics FPS can advance simulated
audio interactions much faster than the real audio mixer runs.

Run from the Godot project:
```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 --script res://tests/enemy_behavior_test.gd -- --require-assets
godot --headless --path . --fixed-fps 60 --script res://tests/enemy_world_integration.gd
godot --headless --path . --fixed-fps 60 --script res://tests/enemy_boss_combat_gate.gd
```
Use a disposable OS/XDG save profile for the last test; it instantiates the
actual game scene and intentionally selects boss chapters as QA checkpoints.

- Behavior **154/154**: all seven real GLBs and five named clips loaded;
  fixed pulse dodge, LOS blocker introduced during committed windup, directional
  melee and charge dodge, exact lane/cone meshes, finite movement, guard
  behavior, authored attack apex, phase progression, local slow, one-time
  rewards and cleanup. 20 real-asset actors, 300 fixed physics ticks: 363.557 ms
  headless wall time, nearest centers 0.7235m, max 2 simultaneous normal locks,
  5 actual hits (39 HP). This is a physics fixture, not GPU FPS.
- World integration **125/125**: six original enemies in each of 5 real rebuilt
  sectors, all physical capsules grounded and clear, all production player
  walks ~9.87m from the initial spawn into encounters, HP 100→84 in every
  sector, inactive-player cancellation and group removal on unload.
- Production boss combat **41/41**: one validated initial nearby position
  per actual story boss chapter, then only production player camera-look,
  analog movement and HUD attack signals, normal raycast damage, energy and
  cooldown, all 3 phases, real campaign defeat and extraction markers.
  No enemy HP assignment, no direct take_damage by the combat script, no
  repeated repositioning. A second stationary negative-control per boss
  established the threat is real when tells are ignored.

| Boss | Health | Arc attempts / hits | Simulated combat time | Headless wall time | Movement | Player HP | Stationary HP after 13s |
|---|---:|---:|---:|---:|---:|---:|---:|
| Rust | 305 | 14 / 14 | 8.20s | 0.426s | 23.71m | 100 | 66 |
| Silence | 322 | 18 / 18 | 10.33s | 0.568s | 31.24m | 100 | 55 |
| Zero | 390 | 13 / 13 | 7.67s | 0.387s | 21.67m | 100 | 28 |
| Captain | 495 | 16 / 16 | 9.27s | 0.376s | 28.48m | 100 | 40 |

The synchronized scripted bot has perfect repeated aim and deliberately
responds to every tell, so its 7.7–10.3s boss times are a lower-bound-like QA
fixture, not representative novice or expert human times. They remain below
the aspirational 12–25s for skilled player at this tested behavior. The
1.74× HP tune was capped deliberately to avoid turning fights into sponges;
further pacing requires human/device playtest. Stationary threat control
proves the avoided damage was meaningful. Zero's adaptive parry is exercised
by explicit repeated-front-direction state-machine tests; the dodging production
bot did not receive a parry reduction.

Raw logs: `tests/enemy_qa_behavior.log`, `tests/enemy_qa_world.log`,
`tests/enemy_qa_boss.log`, hashes `tests/enemy_qa_source_hashes.txt`.

### Known limits

No native rendered screenshot or physical Android GPU/FPS acceptance from
this subtask. Virtual Xorg dummy display failed both regular and approved
isolated attempts due UNIX socket listener denial; Godot headless evaluates
game physics and imported scene data, not actual pixels. Character and
environment art teams have their own render evidence. These 320 enemy/encounter
checks (154+125+41) are not a complete human game campaign or proof of AA
art/difficulty quality. The model animations are rigid-joint authored clips,
not a claim of full biomechanical mocap. No source project saves or legacy
Java repository were touched.
