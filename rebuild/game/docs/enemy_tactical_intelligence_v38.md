# V38 QA candidate — tactical opponent identities

## Diagnosis and design decisions

The V37 actor framework already supported authentic capsule collisions, committed warning/attack/recovery states, guarded puzzles and bounded local corner planning. Its normal enemy SEEK decision, however, was largely a continuous function of the player's exact current x/z distance and line of sight. Even behind cover, the goal was the actual current player position; distant actors stopped and waited for an exact range threshold. This made normal foes feel mechanical. The V38 change is a separate decision layer for the three non-boss actors rather than an HP, damage or speed inflation pass.

Primary production references:
- [Epic Games AI Perception](https://dev.epicgames.com/documentation/en-us/unreal-engine/ai-perception-in-unreal-engine): distinguish perception stimuli, current observations and expiring history.
- [Epic Games Environment Query System](https://dev.epicgames.com/documentation/en-us/unreal-engine/environment-query-system-quick-start-in-unreal-engine): positioning informed by visibility, reachability and preferred distance rather than direct pursuit.
- [God of War combat evolution, Mihir Sheth, GDC 2019](https://media.gdcvault.com/gdc2019/presentations/Sheth_Mihir_EvolvingCombat.pdf#page=41): independently budget aggression and positional participation. The existing bounded enemy attack slots were retained; waiting actors have role-specific positioning instead of identical pursuit.
- [Godot CharacterBody3D](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html): keep movement and rendered locomotion grounded in actual physics, not coordinate assignment.

These are principles implemented in our own Godot code, not claims that Unreal EQS, God of War's implementation or a new NavMesh are present.

| Role | What it does without a valid attack | Why the player notices |
|---|---|---|
| Surveyor | Discrete station patrol, witnesses movement, tracks a visible target at useful range, screens sideways and withdraws if crowded | Creates a ranged threat without endlessly walking into the player |
| The Erased | Consistent converging flank until near melee range, then close/pressure | Meaningful lateral route while still advancing; not a scripted sine-wave zigzag |
| Scrap Hound | Stalks at range, circles to maintain space, commits a physically locked dash and resets space after a miss | The player can bait a lunge and see it reposition, not grind in place |

Normal fighters have finite remembered clues of 7–10s while seeking. A sector begins with one local initial alert; thereafter the location of an occluded stationary or distant player is not continually refreshed. Sight requires current unobstructed LOS and same floor. Close body motion above 2.8m/s can give an approximate two-metre-grid clue, not attack authorization. This is deliberately a motion proxy, not a full noise propagation simulation. Sight is broad rather than a narrow vision cone. Attacks still require fresh line of sight for commitment AND damage. A lost clue leads to investigate, search, return and discrete patrol. Resting actors beyond 42m are dormant when no active clue remains; no local nav search or perception samples. Patrol floor support is checked at the existing staggered avoidance cadence, with Cinder's established edge policy retained.

The hostile boss-specific SEEK logic, authored phase changes, guards, special shock/sweep/ringwave/piston/charge patterns, hit radius, damage, timings and attack warning visuals/audio were preserved. All actors still share real collision and movement, bounded shared corner recovery (normal fighters search around their remembered clue instead of hidden player coordinates), original reward/death logic and save schema. No asset or audio file changed.

## Reproducible evidence

Commands from copied project with an isolated XDG profile:
```sh
godot --headless --path . --fixed-fps 60 --script tests/enemy_tactical_intent_gate.gd
godot --headless --path . --fixed-fps 60 --script tests/enemy_behavior_test.gd -- --require-assets
godot --headless --path . --fixed-fps 60 --script tests/enemy_world_integration.gd
godot --headless --path . --fixed-fps 60 --script tests/enemy_boss_combat_gate.gd
```

The new controlled gate is **10/10** and the unchanged task scripts exercise actual Godot bodies and imported assets. Comparison uses V37 source copy independently, not a toggled fake AI. The old version lacks new memory state; this is honestly shown as unavailable rather than inventing a value.

| Measured event | V37 | V38 |
|---|---:|---:|
| Distant Surveyor travel during seven seconds | 0 m | 5.46 m |
| Patrol displacement from spawn | 0 m | 2.34 m (bounded) |
| Erased lateral movement, one-second approach | 0.45 m | 1.67 m |
| Erased forward movement, same approach | 3.59 m | 3.36 m |
| Hound separation change after genuine dodged charge | -0.10 m | +0.64 m (reset charge) |
| Player moves 6m away after cover closes | no memory field | exact old clue retained; 6.0m from actual hidden target |
| Expiry after lost clue | no memory field | zero memory, patrol resumes |
| Near fast motion behind cover | no motion clue | rough two-metre cell, no damage |
| Resting actor beyond 42m | idle | dormant, zero tactical sense samples/searches |

World integration: five rebuilt sectors, actual production player's ordinary movement from spawn 9.87m, each receives bounded damage HP100→84 in both versions. Minimum body separation during encounter: Iron City 1.75→1.01m; other sectors 1.76→1.19m. The check validates capsule clear of architecture at initialization, true movement and attack, no attack while inactive and group cleanup. Not a full game playthrough. Crowd fixture: twenty actors, 300 fixed physics ticks, one representative comparison 422→357 ms elapsed (an earlier candidate run was 415 ms), closest centers 0.718→0.701m, six actual hostile impacts in each, total damage 51→46 HP. This is a CPU-side headless test, not a benchmark of Android GPU or device FPS.

Regression evidence in isolated companion log directory: 154 enemy behavior, 125 world integration, 41 production boss combat, 168 corner, 9 locomotion, 23 pause, 11 Cinder void, 47 Orison recovery and 4 corner-budget checks. Deterministic seed invariance script also exits successfully. Six concurrently blocked enemies received equivalent search opportunities, at most 16 sweeps/frame. Gyrekeeper legacy gate does not reach its Chapter18 prerequisite on either exact V37 baseline or candidate, exits 2; do not misclassify as new tactical failure or bypass the gate. Headless master audio PCM capture is not accepted: baseline 41/51, candidate 39/51, missing actual captured samples on both. No sound assets or warning implementation changed, but a real mixer/Android audio rerun is needed.

## Acceptance scope

This is a measurable tactical/decision improvement, not an AAA or human enjoyment verdict. Boss puzzles are preserved; the three normal roles now visibly take distinct decisions, and the baseline comparison establishes physical differences. Current local planning cannot guarantee a solution to an arbitrary maze, the player-motion cue does not model acoustic propagation, and no human device performance or GPU/animation art acceptance was established. New behavior may affect encounter balance over long campaign routes; independent real player testing remains important. Preserve source before any broader release.
