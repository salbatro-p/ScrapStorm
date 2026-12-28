# v22.12 / code52 — hand preference, input geometry and exploration economy

This candidate builds on the archived v22.11/51. No new combat power or story arc. Existing source, signed APK, saves and main are preserved; the Android device acceptance is independent.

## Touch accessibility and settings
The Display & Controls page replaces the duplicated Master volume selector (which remains in Sound Mix) with a bilingual Touch layout selector. The standard right-aim layout remains the default and older records without a preference restore it. Aim-left mirrors the lower gameplay controls and movement ownership, independently of UI language or RTL. Pause, camera, workshop, reticle and central interaction remain stable. Desktop layout does not move. The current layout applies only after a verified settings commit; failed writes preserve the live and displayed layout, present a localized notice and return to the precise settings page. Input ownership, cancellation and release remain per finger. State transitions now clear the displayed joystick as well as actual movement, and error overlays suspend world simulation.

The first constrained-size test exposed existing 86-unit buttons below the target at 720x405 with simulated system margins. Compact safe-area layout allocates 108-unit targets across all four Settings pages, shop and notice actions rather than enlarging invisible targets on top of neighboring controls. Tested physical projection includes the previous Galaxy A13 2408x1080, 135-pixel / 48dp reference size with left/right navigation and asymmetric reservations. These are simulated geometry checks, not a new physical-device claim.

Primary sources, applied rather than merely listed:
- [Xbox Accessibility Guideline 107 — Input](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107/): give users control choices, keep actual interaction and visible mapping consistent. A left/right preset is a step toward this; not a full remapping or accessibility certification.
- [Android touch target guidance](https://developer.android.com/guide/topics/ui/accessibility/apps): recommends 48dp target dimensions; native Samsung test is still needed.
- [Godot 4.8 InputEventScreenTouch](https://docs.godotengine.org/en/4.8/classes/class_inputeventscreentouch.html): event indices and cancellation enable independent fingers and correct release.

## Expedition truthfulness and safe return
World cards, HUD and workshop distinguish permanent discovery rewards from run-only combat salvage and upgrades. The pause summary reports only discoveries and currency actually committed through the independent story checkpoint; UI counters never write currency. Completing exploration does not close the world. The last Orison decision is now included in the story-identity check before merging a discovery. On leaving a temporary run, the current verified checkpoint is preferred over an in-memory copy. A missing or unreadable expected checkpoint refuses stale restoration, retains corrupt files and exposes explicit recovery/Continue retry. A truly fresh run without a story save can return to its fresh state normally.

All fault injection uses disposable profiles; original earned reference files remain byte-identical. No progress or external physical test results are inferred from fixture screenshots.
