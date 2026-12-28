# v22.19 / code59 exact local QA
149 distinct native invocation gates. 148/149 initially clean; the separate allocation-invariance fixture passed trajectory comparisons but reported a resource cleanup error on exit. Preserved initial log; fixed fixture teardown by allowing cleanup processing and reran both normal and noise fixtures: zero errors/warnings, 490/490 exact state, position, body yaw, damage and health records. All 149 distinct gates now pass. The shipping production source was unchanged after the initial suite.
All three unseeded controller-level routes completed 22/22:
| Route | Distance m | Actions | Physics ticks | Final HP |
|--|--:|--:|--:|--:|
| FPP Normal | 2533.141 | 703 | 35631 | 54.68 |
| TPP Alternate | 2593.552 | 765 | 37420 | 67.24 |
| FPP Hard | 2693.748 | 778 | 38180 | 61.19104 |
All seven choices persist; allocation-noise runs match each of the 22 chapter records for all three route types, exactly equal distance, actions and physics ticks. This is precise test-specific repeatability, not a guarantee of cross-platform deterministic simulation or identical human gameplay.
APK 89,700,668 bytes SHA-256 42b3ddd6d177fe3bf4b39893563e1582e47188f832b273d901a4f8e81e5cfffe, package com.scrapstorm.rebuild.qa code59, API24 minimum, same QA signing certificate, 812 CRC-clean ZIP entries. Physical phone performance remains unverified for this exact version.
