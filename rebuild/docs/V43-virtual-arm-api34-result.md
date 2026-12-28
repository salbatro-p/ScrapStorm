# Exact v43 Android virtual result — 2026-12-28
Firebase Spark (free), Medium Phone ARM API34, landscape, en_US, matrix-1f73fv99iwuq8.
Exact playable APK SHA256 af2d43150dfdc47b4b0d414fb5b97117b5b3b6c259a4b12dddbe4fe52c4e031b. Original Cinder-only runner SHA256 3b5f8a4ed2b43b052fbd5a84d00d2562b8a22436238bd00d10af2b51c03330b5.
Result **0/1** testCinderTimingAndBridge, device execution 1m48s, scenario 1m41s. Stack trace AssertionError: event inertia_arm return, awaitEvent line 104, assistStation line 434, testCinderTimingAndBridge line474.
Actual title raster 2400x1080; chapter16 Continue; actual Cinder cinematic and FPP reached chapter17; native touch enabled optional assist. Actual inertia_arm intake (7.2s), ability intake, held and first crossing progress1. Native TPP reached. Actual native walking positions: near (0, .0217, 19.3809), middle (.00705,.023715,2.46745), return approach (.23421,.023742,-11.41237). 
Final CINDER_NATIVE_SUMMARY 194 checks counted (not 194 passes), 17 taps,26 swipes,5 screenshots; hp=0, energy145, state downed, screen notice, progress1, pos(.019996,.001069,-11.476668), TPP. Intake crossed=true; return crossed=false. Thus assertion timeout is downstream of player death; exact cause/attack not proven. No evidence of defective return latch from this test; cannot pass functional gate.
Actual 5s render samples:
- FPP 44 rendered frames/5527ms=7.960919 FPS, draw_calls222 primitives55908, p95 229.08ms, p99/max385.19ms, scale .55.
- TPP 44 rendered frames/5596ms=7.862759 FPS, draw_calls216 primitives93128, p95 202.73ms, p99 235.24ms, max238.04ms, scale .55.
Both below preliminary 30 FPS. Metrics samples rolling and windows not a sustained thermal benchmark. Not physical smartphone measurements.
Original playable v43 source, user saves and earlier exact physical gate remain unchanged.
Source: actual Firebase execution scenario and log viewer, native test output, not inferred from screenshots.
