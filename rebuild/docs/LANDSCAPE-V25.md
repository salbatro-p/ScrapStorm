# 20.5 landscape-safe candidate

A new v24 real Android virtual test exposed a historical orientation issue rather than a successful routing gate. Firebase matrix-xxkrq1gxd5gaa, Medium Phone ARM API34, configured landscape, 28s, 1 failed. Actual native raster was portrait 1080x2400 and Godot viewport 1280x2844. Reached verified visible title and first cinematic frame, then runner intentionally rejected a cinematic tap outside its landscape-specific physical guard. No camera switch, Android Back or gameplay verified on virtual v24.
Source: https://console.firebase.google.com/project/ultra-pulse-qa/testlab/histories/bh.83a0e7d869fe7345/matrices/7462045570272409454/details

Godot [ScreenOrientation](https://docs.godotengine.org/en/stable/classes/class_displayserver.html): project handheld orientation 6 allowed arbitrary sensor rotation. Changed to 4 (sensor landscape, permitting either landscape direction). APK manifest inspected with aapt2: orientation changed from 13 to 11, the Android userLandscape setting. The instrumentation now validates rendered raster and actual Godot viewport are landscape (and aspect ratio consistent) before touches; no cheating through manually forcing camera or changing system settings. Existing v24 safe-area, Back routing, UI and persistence source unchanged. Native headless system_back_gate now 11/11, including explicit mobile orientation configuration.

Latest APK v20.5, versionCode25, min API24, target36, ARM32/64, same QA signature v2/v3.
APK SHA-256 4b131e11f7199f6ff4a48ba8acff0523f1aa161ee39e45db51896e9ba57f8deb.
Runner SHA-256 54b1c817d2ff030e3a12d4a853d560bd71811de838e7baa4ad7c20319ae7bd22.
Actual on-device v25 acceptance pending. Do not transfer v23 physical FPS to this binary. Free physical quota reached for current day. Original main and v24 candidate retained unchanged.
