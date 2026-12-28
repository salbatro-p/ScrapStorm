# Enemy attack cue language — v22.25 / code 65

## Design
The player should recognize a committed attack without requiring sight of the opponent. Xbox Accessibility Guideline 103 (https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/103) supports redundant sensory communication. Four original nonmusical mechanical cues are generated procedurally: melee double latch, pulse electrical flutter, charge turbine scrape and shock pressure thumps. They identify onset, not the countdown. Existing special boss sweep, ringwave, and piston sounds remain unchanged; no new audio node is allocated per actor.

## Engineering
The enemy emits start only once on a real committed windup, and owner-specific cancellation on commit, interruption, removal, or reconfiguration. The original eight-voice bounded spatial mixer pools sounds, caps shared enemy warnings at two concurrent voices, separates these cues from footsteps and reassigns ownership on reuse. A stale owner cannot stop a new source. Existing audio RNG state is not consumed; combat and timing are unchanged. The mixer routes the cue to the existing Cues control and pauses with the live simulation.

## Verification
Cues gated in real Main and captured from the audio bus: valid PCM for each style, nonzero measurable peaks, pause silent, and Master output silent when Cues muted. Original signature piston plays only its pre-existing cue. Verification explicitly distinguishes test-only forced windup fixtures from full natural campaign routes.

Initial full test found mismatched version expectation (fixture still expected code64), and one late unmuted block/master-limiter tail contaminated the mute recording. Both fixture issues were corrected: version check now matches code65, and the mix thread is drained after mute before measuring a new attack. Five fresh-profile repetitions each passed 51/51 with zero measured muted peak. Historical failure logs are retained in the QA evidence, and all gates are re-run.
