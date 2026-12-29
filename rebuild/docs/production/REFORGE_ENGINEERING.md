# ScrapStorm Reforge — engineering decisions (v22.36 / candidate 76)

Design target: Asterion as a failed industrial ark, not VESPER's fantasy adventure or ISFET's squad arena. This candidate prioritizes coherent movement, spatially readable engineering modules, an original visual vocabulary, and real-device-aware budgets. No final AAA claim.

| Research from developers / engines | Application | Acceptance witness |
|---|---|---|
| [Epic's Lyra animation](https://dev.epicgames.com/documentation/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine) and [distance matching](https://dev.epicgames.com/documentation/unreal-engine/distance-matching-in-unreal-engine) | Motion-facing body and speed-matched contact cycle, retaining camera-relative controls; explicit clip priority, no idle while walking | player and contact-motion gates; actual FPP/TPP renderer captures |
| [Epic physics traces](https://dev.epicgames.com/documentation/unreal-engine/traces-in-unreal-engine---overview), [Godot ray casting](https://docs.godotengine.org/en/4.0/tutorials/physics/ray-casting.html) | Real environment line-of-access for interaction, targeting against both body and camera, local sampled walkable detours | controlled before/after cover gate; industrial module and survey route gates |
| [Microsoft XAG 112](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/112) and [UI focus](https://learn.microsoft.com/en-us/gaming/game-bar/designguide/widgetui) | Predictable navigation, visible selected rail/check and mirrored RTL ordering; actual destination visible in job briefing | bilingual responsive HUD / field tips; actual native screenshots |
| [Epic HDRI backdrop](https://dev.epicgames.com/documentation/en-us/unreal-engine/hdri-backdrop-in-unreal-engine), [Godot PanoramaSkyMaterial](https://docs.godotengine.org/en/stable/classes/class_panoramaskymaterial.html), [Arm rendering pipeline](https://developer.arm.com/community/arm-community-blogs/b/mobile-graphics-and-gaming-blog/posts/mali-performance-1-checking-the-pipeline) | 12 independently authored HDR environments and separate lower-cost profiles; visual shell changes without hidden alteration of collision | 12 independent radiance checks, 11 unchanged physical fingerprints, paired actual GPU-command counts under software rendering |

## Player experience

- The old third-person animation selector could choose Idle before the requested movement clip. The new player turns with actual movement, uses contact-matched gait, handles close-wall camera compression, and shows two pressure-suit arms with distinct controls and no measured control-overlap in tested touch layouts.
- Compact suit, new helmet and life-support pack use the original joint hierarchy and animation data. FPP colors match the suit. 
- COMPRESS, SALVAGE and DEFLECT are named and illustrated consistently in the interface. Servo Jammer only influences nearby visible forward machines and does not globally change time. Relay Cascade acquires the first physical aim target, arcs to at most two other legitimate conductors, spends nothing if no target. Saved upgrade IDs and prices remain stable. These are fictional game mechanics.
- Original industrial receiver, grounded survey glyphs, open field plates, three newly authored non-musical effects; actual interaction prompt cannot authorize progress through solid cover. The Echo Thread target and visible receiver match at 1.26 m.
- Maintenance orders retain the existing interconnected story and 22 chapters, show an actionable task independent of narrative, use the actual sector backdrop, and preserve Arabic and English. No additional story copied from other games.
- Real native captures and UI layout tests are local evidence; software WebGL / llvmpipe are not mobile GPU evidence.
- Base route terrain topology remains unchanged; further actual level reauthoring and human visual acceptance are open. The new QA Android package is side-by-side, not a replacement for the previous production save.

## Mixed pointer correction (v22.36)
The independent desktop/touch fixture exposed extra attacks from a touch-emulated mouse press, including unwanted charge spending. The [Godot InputEvent device ID](https://docs.godotengine.org/en/4.8/classes/class_inputevent.html) differentiates synthesized mouse events from physical ones. Only the emulated gameplay mouse event is ignored; native touch, desktop mouse and UI processing stay intact. Negative v22.35 gate 5/9; corrected 9/9; real touch-mode Orison route 28/28 and three full 22-chapter runs.
