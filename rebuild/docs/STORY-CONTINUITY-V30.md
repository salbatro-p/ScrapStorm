# v21.0 · Story continuity and mobile render candidate (v30)
Preserves original main and v29. QA only, no physical acceptance for this exact APK.
- Original roof locks stay destroyed after chapter 1, both when entering chapter 2 and when loading a chapter 2 checkpoint. Flush scars preserve coordinates without respawned blocking geometry or duplicate reward. The opening roof actually animates; 41/41 continuity checks.
- Ten bilingual actionable field tips, first touch/desktop tailored. 22-point final tips; 1,680/1,680 across 240 layouts.
- Original gauntlet surfaces 24 to 12 for Performance only; 19,776 triangles unchanged, original emissive lens kept separate; exact authored transforms, animation, geometry and vertex attributes. 279 validator checks and 107 runtime checks. Matched 5 poses: draws 191 to 179, primitive count unchanged (55,282), image differences in gauntlet crop about 0.013/255 MAE.
- 30 headless regression scripts passed; one expected injected backup failure was recorded by persistence test. Automated controller route: ten chapters, 885.669 m, 251 actions, no developer movement bypass, not human gameplay.
- Firebase virtual run matrix-e0dhu8ar1h3fa: 92/93, FPP 9.859 FPS and TPP 10.804 FPS, only FPS target failed. Actual device verification pending. Android release criteria not met. Best virtual run does not prove controlled causal speedup.
- Signed QA APK SHA256 b848fbcdd47530a17c1826429172a5205d03b0043e4de0d8a6dc10bfb798b1e5. Min API24, arm32/64.
