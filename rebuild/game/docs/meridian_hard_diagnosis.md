# V38 Meridian HARD controller oscillation — independent diagnosis

## Scope

The original integrated V38 QA source and original route gate were preserved. An isolated candidate copy and an enemy-only V37 control (all other integrated code unchanged) recorded full New Game HARD routes. The instrumented tester only observed player contact normals, target visibility, enemy location/state and AStar path/direction, at 60-tick cadence. No runtime change or developer privilege.

## Reproduction and cause

- Integrated V38 with untouched route logic: Chapter 15 never reached extraction within its unchanged 210-second limit. Player physically travelled 624.82 m in this chapter; it was largely repetitive motion. Candidate full route exited 1 with 15/22 chapter entries.
- V37 enemy-only control (same integrated main, camera, companion, assets): 22/22 chapters, exit 0, 778 actions, 38,180 ticks, 2,694.21 m. Chapter 15 completed in 35.2 seconds with HP100, progress1 and 526→589 scrap.
- Candidate V38 reproduced the exact same player positions after the earlier real battle. In the recurring four-second loop: (7.209, .0217, -1.791), (7.226, .0217, -1.774), (7.823, .0217, -1.177), (7.806, .0217, -1.194).
- Path heads alternated between (8,-1) and (7,-2), with joystick commands flipping approximately (0.970,0.244) / (-0.970,-0.244). Full-speed path following and periodic integer-grid replanning selected opposite sides of the diagonal boundary.
- Only a floor contact (normal 0,1,0), no wall contact. The remaining Hound was 30–36 m away, outside attack range, with no active attack. Station C at (-17,1.9,-17) was visible and the player remained at HP100. It was **not** a blocked physical passage or an enemy collision. The new tactics changed the earlier battle trajectory and exposed a pre-existing synthetic-controller weakness.

## Correction

In the test-only `go_toward` function, and only during the Meridian first chapter, look at up to three subsequent AStar waypoints. Advance the path head only when the existing player CharacterBody3D's actual swept capsule verifies the segment is clear, within 3.6 m. This does not change the actual player transform, collision, AI, level, movement speed, existing thresholds, attack behavior, reward logic, mission gate, test timeout or success criteria. It replaces only an artificial controller input decision. The original unmodified failure is retained in logs; no failed result is overwritten or relabeled.

- Corrected instrumented candidate HARD route: Chapter15 completed in 33.1 seconds, 154.99 m, HP100, progress1, scrap550→613; entered the next chapter. All three enemy rewards were earned; no enemies disabled.
- Full corrected diagnostic run: 22/22 chapters completed, exit0, 790 normal actions, 37,497 physics ticks, 2,672.17 m, eight Prism casts, no failure.
- Clean 13-line tester patch: `qa-route-lookahead.patch`. Exact latest integrated source copied into `v38-routeverified` and run in independently isolated profiles. Final clean-run summary follows.

## Evidence paths

Raw instrumented candidate/control/repaired logs: `scrapstorm/v38-harddiag/evidence/{candidate,control,repaired}.log`.
Clean rerun logs: `scrapstorm/v38-routeverified/evidence/` and exact source digests in `source-sha256.txt`.
These are automated Godot production input-route checks, not a human or physical Android performance playtest.

## Final clean-route outcomes

| Route | Chapters | Actions | Physics ticks | Distance | Prism casts | Exit |
|---|---:|---:|---:|---:|---:|---|
| FPP normal | 22/22 | 686 | 35304 | 2511.12 m | 8 | 0, no failures |
| FPP hard | 22/22 | 790 | 37497 | 2672.17 m | 8 | 0, no failures |
| TPP normal (alternate choices) | 22/22 | 757 | 36152 | 2550.47 m | 8 | 0, no failures |
| TPP normal (main choices, additional) | 22/22 | 754 | 36970 | 2605.77 m | 8 | 0, no failures |

All four fresh New Game routes used the 13-line clean QA patch; baseline and original failure retained separately. Runtime main, companion behavior and enemy source SHA256 matched the root integrated source after completion.
