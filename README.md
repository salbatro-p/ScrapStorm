# ScrapStorm — آخر شرارة (The Last Spark)

Native Java Android game, OpenGL ES 2. No engine, no dependencies.
Story: 10 chapters (Darija + English), 5 open worlds, villains, boss fights,
demolition physics, magnet, lightning, shield, slow-time, meteors, shop/upgrades.

## Build locally (no GitHub Actions minutes)
Requirements: JDK 17, Android SDK platform 34 + build-tools 34.0.0, Gradle 8.7.

```bash
export JAVA_HOME=$HOME/workspace/android-toolchain/jdk17
export ANDROID_HOME=$HOME/workspace/android-toolchain/android-sdk
gradle assembleDebug
# APK: app/build/outputs/apk/debug/app-debug.apk
```

Assets (KayKit CC0) live in `app/src/main/assets/{city,spooky,space,actors}`.
See CREDITS.md for licenses. CI workflow also fetches them.

## Verification
Compile + APK inspection + static audit each round. Galaxy M12 playtest is the real test;
nothing is claimed device-verified from assistant-side checks.

Plan: docs/PLAN_AAA.md · Story: STORY.md
