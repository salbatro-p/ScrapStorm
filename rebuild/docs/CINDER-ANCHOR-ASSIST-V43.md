# Cinder Gyre v43 — optional input timing and real lock-state feedback

Candidate extending the separately archived, locally verified v42. No new arc,
ability, combat damage, collision, bridge speed, alignment tolerance or story.
Default Precise mode is unchanged; no old save automatically enables assistance.

## Evidence-based design
Actual center pass duration from authored amplitude 9.5m, rate .46rad/s and
tolerance .63m is about .289s. This is a potential barrier on a low frame-rate
device, not an observed human failure. Xbox Accessibility Guideline 107 discusses
alternative controls that reduce precise/repetitive input demands:
https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107

Settings > Comfort offers opt-in Assisted. A correctly aimed, in-range, visible,
misaligned station can be armed with one press; the same control cancels. The
normal physical alignment gate and cost path remain authoritative. Pending consent
expires in 7.2s, does not charge energy or advance objectives, is never serialized,
and is cancelled for lost aim, range or LOS, insufficient energy, pause, focus
loss, death or scene transition. It cannot activate a different station. The
original precise mode remains independently tested.

The six already-authored trim/seam meshes on each bridge use a separate opaque
status material, which changes gold to teal only when the real mechanism is held.
No new geometry, collision or light; no flashing. Occupied safety holds retain
the real visual lock, release restores the original color. The HUD also presents
a cancellable armed state and countdown dial.

## Working candidate gates
- 38/38 actual native Main checks: two ordinary crossings, TPP ward with actual
  approach, strict rejection, assisted alignment, cost once, independent save,
  actual physical occlusion, input and settings. 101.52m normal movement.
  The first fixture failed 33/35 because the TPP camera at the specified spawn was
  13.33m from the ward, outside the unchanged 12m limit. The revised fixture checks
  actual range rejection, then physically walks to a valid distance of 8.995m.
- 22/22 additional native safety checks: actual keyboard activation/cancellation,
  low charge after arming, focus notification, bounded timeout negative fixture,
  actual walk outside range, actual defeat, no pending serialization or source
  overwrite. The timeout explicitly freezes only a misaligned mechanism in the
  test fixture, not gameplay. Initial parse error retained separately.
- 8,890/8,890 actual native layout, five viewport sizes, EN/AR, touch and desktop
  selectors/input. The first layout gate failed 5 English desktop captions
  ("K · CANCEL" exceeded available width by 4px). Corrected caption; kept explicit
  K hint in the desktop status message. No hiding the original failure.
- 38/38 real deck signal checks: independent materials and all six existing
  meshes, actual latch/release, occupied safety and render profile behavior.
- Two seven-stage actual WebGL render/interaction runs, all 7/7 zero errors,
  including actual synthetic touch at native Godot buttons for settings, arm,
  cancel and rearm, actual next latch and traversal. Controlled screenshot only
  holds the physical phase to observe pending state; actual latch and crossing
  resume normal simulation. B screenshot shows actual teal deck rails/seams.
- Independent complete assisted TPP route (no initial save/debug grants),
  18/18, 2,098.51m, 5 explicit arms, 4 actual latches, 2 bridges, 2 ward openings.
  The original assisted bot run fell in chapter18; it chose the 9.8m actor
  distance while the TPP camera exceeded the true 12m range. No game change was
  made to fix this: the successor controller uses actual camera range and
  physically walks closer. Both raw logs are retained.

## Native Android diagnostic preparation — not performed
A separate Firebase instrumentation method testCinderTimingAndBridge was added,
with read-only debug Cinder status/phase/target telemetry (44 actual native
debug frames, 7 arm events, pending and held witnesses). It uses actual Android
UiAutomation touches, real screen captures, actual camera/movement/phase, separate
FPS thresholds, and verifies both bridge crossing events. It runs only on
disposable Firebase devices. Fixture derived from a completed v38 controller
checkpoint SHA 0eb6290fca17dfc23cf597a661b9396352026c5e04f62fa2879867256f7938d1,
742 earned scrap, 468 spent using production Campaign.buy, 274 remaining;
fixture SHA a921807b2dbe93777d575482e5c779b06536131a72c55c1c5048bb221f3e36b0.
Runner compiled and signed with same QA certificate. Not a whole native
campaign or evidence of actual Android execution. No paid lab, no personal
data; scheduled earlier exact v33 physical test remains independent.
