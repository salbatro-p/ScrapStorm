# Cinder Anchor timing: accessibility investigation (not yet applied)

Existing bridge AMPLITUDE=9.5m, RATE=.46rad/s, ALIGN_TOLERANCE=.63m.
At center the lateral speed is 4.37m/s and the real valid range over
one crossing lasts 2*asin(.63/9.5)/.46 ≈ 0.2886 s. A 30 FPS frame
sequence sees about 8.7 frames; a 5-6FPS virtual device may see just
1–2. The 0.10s label refresh consumes some of the available time.
The physical gate intentionally requires actual alignment. This calculation
does not establish that a human has failed to use the control.

Primary research: Xbox Accessibility Guideline 107
https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107
emphasizes evaluating timing, speed and repeated presses in addition to
remapping. It motivates an accessible alternate input, not deleting the
actual physical puzzle or increasing damage.

Isolated future candidate after v42 checkpoint:
- Settings > Comfort: optional "Assisted Anchor timing", existing strict
  mode stays available and baseline default. Single press at a currently
  visible station can arm until next exact alignment (bounded <7 s).
  No repeated press or prolonged hold; second press cancels. Clear status
  and countdown, English/Arabic, no extra power or button.
- At every physics tick, require current player active, same live sector
  and station, range/LOS/aim validity, adequate current charge/cooldown,
  no occupied different bridge, exact physical alignment. Only accepted
  latch performs existing payment/effect/sound/marker move. Cancel on
  lose focus, pause/menu, checkpoint change, target move, death, no
  energy, timeout, or user cancel. Never set bridge/player position.
- Strict mode untouched, old tests retained. New actual Main native gate:
  fixed valid wrong-phase button input strict rejection; assisted arm
  with no energy spend, no objective increment; actual next aligned
  latch once, paid once, crossing still requires physical walk; user
  cancel; LOS, distance, aim, pause, death/rebuild and save persistence
  negative cases; no stale auto-cast after resume. Actual HUD touch
  and keyboard action, 9-world EN/AR safe-area layout; real WebGL at
  throttle sample with honest performance distinction.
- Existing station targeted by actual aiming; no automatic aim snapping
  or bypass. The timing setting must apply to ward as well, without
  opening guard until exact authored angle. Reject if design complicates
  UI or causes unintended auto-actions. Do not start Arc VI.
