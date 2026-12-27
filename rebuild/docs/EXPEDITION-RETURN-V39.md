# Expedition return — v39
## Design & implementation
The player can revisit the sectors present in their actual story checkpoint, not unlock a future sector from a menu. A locked card omits artwork and names; all eight unlocked cards use small original images captured from the actual Godot renderer. The unlocked selection enters a live 4.8-second authored camera track with unique shot/title/caption and a 1.6-second reduced-motion static alternative. Skip works, including system Back. No new combat ability was added after Prism Link; this adds depth without new buttons.
An expedition copies current story state in memory and permits one-time recovery of missed records and echoes, including two newly authored Meridian records. The story file is reread and saved with verified staged commit. Only actual discoveries and their exact reward merge; expedition-only purchases and combat loot stay local. If writing fails, the record stays unclaimed. An ordinary revisit doesn't rewrite the save.

## Verified evidence, not device certification
- Exact actual expedition gate 71/71: visiting all eight sectors, physical collection 153m, no duplication, source earned checkpoint hash preserved, wall and write-fault negative controls.
- Physical record gate 197/197 across all 16 records, roughly 920m actual input; optional records never substitute story objectives.
- Return cinematic gate 108/108, sixteen FPP/TPP runs, 81 sphere-clearance samples per route, frozen gameplay, skip/normal/reduced-motion and save preservation. Stronger transition check first caught a 3.65m TPP snap; fixed camera initialization reduced maximum measured TPP frame jump to ~0.02445m; FPP ~0.05112m. No body transform or collider removal.
- Three autonomous whole-story controller routes (normal FPP, alternate TPP, Hard) reached all 16 chapters with no debug movement or currency grants. Distances 1835.81m,1917.12m,2005.35m. Human and physical Android experience remain unverified.
- Actual WebGL screen captures include locked and fully unlocked English/Arabic menu, gameplay and all eight live cinematic shots. Original render-derived preview assets total ~112KiB. Card contrast computed conservatively against worst thumbnail pixels: text >=4.5:1, non-text icons >=3.0:1; 32 checks pass. This is not native device accessibility certification.
- Original local regression gates remain in source; all actual runtime changes are candidate-only, main/v33/v38 preserved. Render timing in software is not a phone measurement.

## Primary engineering references
- Santa Monica Studio, [God of War Ragnarök New Game Plus](https://blog.playstation.com/2023/04/05/god-of-war-ragnarok-new-game-plus-is-available-now/): preserve replay rewards and keep story-dependent access gated. This game uses its own expedition model, story and assets.
- Microsoft [Xbox Accessibility Guideline 114](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/114): communicate navigation context and consequences before activation.
- Preview contrast follows the relative-luminance technique; a measured conservative asset bound is distinct from actual Android scanner output.
