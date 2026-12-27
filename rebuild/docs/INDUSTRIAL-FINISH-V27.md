# Industrial Finish 20.7 — candidate, not release
Preserve official main and checkpoints. This candidate extends Signal Forge from source-exact 20.6.

## Material direction and quality tiers
Five original procedural sets, 15 seamless 256×256 albedo multiplier / positive-Y normal / linear roughness textures, reproducible via `python tools/materials/generate_finishes.py`. Distinct painted steel, oxide, cryogenic glaze, wet pressure alloy and woven thermal composite. Base palettes and emissive wayfinding remain. Texture resources and mip levels are shared within the active sector. Balanced loads/binds only albedo; Quality binds all three and world triplanar UVs prevent the stretched-box texture look. Performance binds none of these maps and retains the same mobile batching and exterior-key illumination as v26.

A matched WebGL fixture records 10 pairs in real Godot Compatibility rendering: identical cameras, draw calls and primitive counts at every view. Visual review rejected excessive normal strength on painted steel and reduced it selectively; calibrated the exterior-deck light in Balanced/Quality only. White-clipped pixels (all RGB channels >=250) in the exterior close-up dropped 1.054% to 0.159%; broad view 1.181% to 0.640%. Emission remains readable. This is a measured image statistic, not native GPU performance or AAA art certification. See surface-comparison-v27.json.

## Audio, immersion and feedback
Original **non-musical** effects, no downloaded sounds: 35 distinct mono PCM clips (32 kHz effects, 24 kHz periodic ambience including five sector-specific six-second loops). Source generator `tools/generate_sfx_pro.py` replaces the old baseline generator for this candidate. SHA, peak, RMS and endpoint metrics in `game/assets/audio/audio_manifest_pro.json`; no clipped input samples. Ambient waveform wraps rather than adding repeated fade gaps. Eight-voice bounded spatial mixer, per-family limits and explicit warning/ability priorities. Audio pitch uses independent RNG, not physics RNG. Direction-dependent damage and shield feedback is world anchored, capped at three cues; no marker for rejected hits or no direction. Reticle stops processing when idle. Pause clears residual camera shake. Measured grounded displacement triggers sector-specific footsteps, not input alone; no steps while rotating or running into an obstacle.

Native Godot Dummy driver produced actual mixed PCM through AudioEffectCapture; single arc and 8-voice stress mix nonzero, under full-scale. Master hard limiter ceiling -1dB and bounded spatial gain. This is engine PCM evidence, not speaker listening/Android audio hardware measurement.

## Arabic bug and preserved regression
Actual 20.6 WebGL Arabic combat printed TextServer invalid font-data errors on dynamic Arabic world labels. Explicit Noto Arabic fallback fixed this. First revision changed Latin waypoint metrics and failed 9 existing world-bound checks. Rejected that build; retained original default Latin waypoint glyph metrics and switched to explicit Noto only when Arabic shaping is needed. Original unchanged `waypoint_transform_gate.gd` returned 29/29. Static English world signage uses explicit Jost; no new colliders. Test retasks Arabic after actual damage and switches camera/menus using touch. The newly added surface gate verifies shared textures, mips, geometry, all three profiles, and bilingual captions.

## Device gate
20.6 exact native virtual matrix-ou0h0d2zkwb8a: all functional stages including FPP→TPP→FPP, actual Android Back, Arabic settings/resume and 8.72m motion; 76/77 conditions, final 30FPS requirement failed on virtual (6.62 FPP, 7.8 TPP). 20.7 exact candidate extends runner with grounded footfall and ability witnesses, preserving old 30FPS threshold. Firebase Spark virtual matrix-3t3ha7aguawa4 is the exact 20.7 candidate run. Physical A13 retest still required, do not treat virtual timing as Samsung.

## Primary engineering references
- [Godot Standard Material3D](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html): triplanar, albedo, normal and roughness maps.
- [Godot importing images](https://docs.godotengine.org/en/latest/tutorials/assets_pipeline/importing_images.html): mipmap filtering; include authored import metadata.
- [Godot GPU optimization](https://docs.godotengine.org/en/latest/tutorials/performance/gpu_optimization.html): fewer shared materials, lower-quality variant, bandwidth and overdraw.
- [Epic mobile optimization in Fortnite](https://dev.epicgames.com/documentation/fortnite/mobile-optimization-in-fortnite?lang=en-US): lower-tier material and lighting settings, preserve clarity and draw-call budgets.
- [Godot audio effect guidance](https://docs.godotengine.org/en/stable/tutorials/audio/audio_effects.html) and [Hard Limiter](https://docs.godotengine.org/en/stable/classes/class_audioeffecthardlimiter.html): actual bus peak protection.
- [AudioStreamPlayer3D](https://docs.godotengine.org/en/4.5/classes/class_audiostreamplayer3d.html): distance and spatial gain control.
