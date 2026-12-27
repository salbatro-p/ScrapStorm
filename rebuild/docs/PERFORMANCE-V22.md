# Version 20.2 / mobile rendering budget

Status: candidate, not an accepted release. Original main remains v19. Physical A13 v21 failed after entering play, with 4–6 engine FPS and a subsequent process crash. Loading-to-first-rendered cinematic interval was 29.048 seconds. Cause of crash not established.

## Engineering response
- Performance profile groups static meshes by surface type and uses MultiMesh instance colors. Transforms, collision definitions, gameplay assets, and positions remain unchanged. Balanced/Quality retain original rendering batches and lighting.
- Performance uses simplified mobile floor/material shaders, a single directional light and no ornamental shadow/light passes. The lamp remains functional. 0.65 scale affects 3D rendering only.
- Startup separates the visible menu from sector construction, waits a rendered frame, and reports load/first-render stages. A state-routing defect in returning from title settings was fixed. FPP gauntlet framing and proximal waypoint labels were adjusted.
- See AAA-ENGINEERING-RESEARCH-AR.md for first-party source references, technical rationale, and the distinction between implemented changes and future work.

## Local evidence (Godot 4.8 Compatibility)
Render-budget gate 35/35 across five sectors: 3,782 static instances retained with matching transforms, all 305 collision shapes retained with identical transforms and bounds. Static batches: 30→8, 27→8, 24→11, 23→7, 26→11. Restoration to original rendering profile verified.
Moving-camera gate 10/10, 11.62m natural movement and maximum per-frame displacement approximately 0.1436m; no intrusion, rapid reversal or frozen input. Integration 30/30.
Performance-profile campaign automated actual movement and ability input: ten chapters reached ending, 919.1358m, 273 actions, no teleport, direct health modification or debug grants (not a human playthrough).
Integrated exact WebGL gate 33/33 (FPP/TPP, movement, actual attack, pause, Arabic, Settings back), 53 engine frame samples, no browser errors. Software SwiftShader results are not physical mobile performance and are not a controlled cross-build A/B.

## Exact device candidate
Android package com.scrapstorm.rebuild.qa versionCode 22, versionName 20.2-mobile-budget-qa, API24 minimum, ARM32/ARM64, offline except OS vibration permission. APK SHA-256 4bc5b09964a18643fcdd078cdc1d5615df1f34b437e04548be651ba2939fb86d.
Runner SHA-256 ad188ca5381f1d0e94dabead816d64cd24afcea778afab008e8cbceb9cf002ae.
Spark physical A13 native run SCRAPSTORM-V22-PERFORMANCE-FPP-TPP submitted, matrix-wkixj8f4mp57a.
https://console.firebase.google.com/project/ultra-pulse-qa/testlab/histories/bh.83a0e7d869fe7345/matrices/4774272805177204492/details
Result pending at submission. Runner demands actual visible menu and real movement, both five-second FPP and TPP measured windows >=30FPS, not merely successful UI events. No claim of phone acceptance, full human campaign, thermal fitness, or AAA artistic approval.
