# ScrapStorm v22.25/code 65 — exact local QA
Based on frozen v22.24, adding owner-scoped original nonmusical enemy warning sounds. Same signed QA package/API 24 minimum. No change to gameplay timing, collision, damage, campaign economy or save format. All three complete 22-chapter automated campaign routes remain identical at the chapter-record level.

The native warning test has 51 checks, including actual audio capture and muted master output. Five independent repeated runs passed all 51 after explicit audio-buffer drain; historical fixture issues are documented rather than erased. Full exact native regression is 156 gates. Native/headless and local WebGL render evidence must not be confused with a physical Samsung test. No phone performance is asserted for this version.

See V65-ENEMY-ATTACK-CUES.md, the cue generator and original sound manifest. Original main and previous versions remain preserved.
