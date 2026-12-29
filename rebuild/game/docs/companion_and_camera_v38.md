# v22.38 Reforge candidate — readable FPP and companion agency

## Production research and decisions
- [Naughty Dog — Ellie Buddy AI, GDC](https://gdcvault.com/play/1021010/Ellie-Buddy-AI-in-The-Last-of-us): a companion should be useful and expressive without disrupting the player's pace or aim. Zez's safe rear/side escort, local scanning, threat response and collision-swept movement follow that principle.
- [Naughty Dog — Context-Aware Character Dialog, GDC](https://www.gdcvault.com/play/1020951/A-Context-Aware-Character-Dialog): short dialogue gated by actual world context. Story lines have priority; cues are bilingual, visibility-conditioned and rate-limited.
- [Epic Games — AI Perception](https://dev.epicgames.com/documentation/en-us/unreal-engine/ai-perception-in-unreal-engine): world observations, not global omniscience; the scout's sight queries are physical geometry rays.
- [Godot — PhysicsDirectSpaceState3D](https://docs.godotengine.org/en/stable/classes/class_physicsdirectspacestate3d.html): bounded collision queries and shape casts. The scout uses a sphere-volume sweep at each physics step, with decisions at 5Hz.

## Actual changes
Zez: old behavior interpolated directly to a world position beside Saqr without testing walls. New behavior selects up to five clear escort slots or a bounded local detour, slows, holds if blocked, regroups when a route exists, observes nearby visible threats, scans physically visible relevant objectives while the player is stationary, and chooses an animation appropriate to movement. No teleport, health/reward/quest mutations, or new save schema. Story dialogue takes priority over cues. Nora turns toward the nearby visible player and animates normally, then returns to her idle orientation. This is **local navigation**, not global path planning; an inaccessible scout can wait behind a barrier.

The user's earlier visual preference for the original v36 gauntlet framing is restored (scale and camera offsets, lower resting wrist). Wrist-only corrections were applied to immutable v36 models; geometry, textures, finger tracks and all other binary geometry bytes remain unchanged. Primary hand stays visible, support enters only for abilities that call for it. FPP ↔ TPP uses uninterrupted cross-fading visibility through constant-size lowering and physical camera travel.

## Native gates
- Companion behavior fixture: 8/8, sealed wall remains un-crossed after four seconds; bounded sweep max 0.1051m/tick; open passage allows regroup, visible scan + threat, occluded threat not detected, no repeat cue, pause.
- Real chapter 4: 6/6, player moves, companion follows with no sampled overlap, pause holds, no progression mutation.
- Real chapter spawn clearance: 38/38 across chapters 4–22.
- Contextual hand input: 8/8; camera continuity: 12/12. Maximum sampled camera travel 0.24135m/tick at transition, mid-reversal 0.05428m, no empty gear/body frames.
- 189 native render frames at 960×540 (software OpenGL). Evidence is real render, not target-phone FPS nor independent subjective art approval.

Hostile tactics details: see enemy_tactical_intelligence_v38.md. No gameplay release approval or Samsung performance claim until exact candidate physical testing.
