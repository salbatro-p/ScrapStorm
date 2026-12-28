# v22.17 / code57 exact local QA
144/144 native distinct invocation gates passed, zero engine errors. Includes 21/21 real motion/blocked animation checks, 9/9 runtime rate, slow-time, pause, visual-facing and attack-pose checks. Seven roles in matched traces, 490 actual samples, exact equal collision-resolved trajectory, body yaw, state, health and damage. Prior v22.16 corner and budget gates remain green.
Three complete controller-level, unseeded New Game routes completed all 22 chapters:
| Route | Distance m | Actions | Final HP |
|--|--:|--:|--:|
| FPP Normal | 2599.906 | 706 | 73.124 |
| TPP Alternate | 2584.364 | 765 | 88.336 |
| FPP Hard | 2679.308 | 789 | 44.2564 |
All seven choices remain recorded. Matched Godot WebGL test fixture five captures per version with actual blocked actor body position and visible animation difference. The initial motion diagnostic used instantaneous step speed, which missed low net progress under collision jitter; refined .25 sec window and original negative evidence preserved. Initial slow-time test started the actor outside detection range; the corrected fixture used a real within-range pursuit and passed.
Physical Android and human gameplay remain unverified for this exact version. No final/AAA certification.

APK ScrapStorm-LastSpark-v22.17-QA.apk: 89,684,284 bytes, code57, API24 minimum, com.scrapstorm.rebuild.qa. SHA-256 3f20f9b4b0c838f4cccbe3667783a8e93ef247fad528833d7933c6360732a1af, same QA certificate, 812 ZIP entries CRC clean. Test fixture source excluded from production APK.
