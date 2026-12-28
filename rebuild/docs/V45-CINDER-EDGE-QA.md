# v22.5 / code45 Cinder edge and exact trim instancing — QA only

Parent exact code44 diagnostic commit 8309daa3e47f05778e57ee6f99e1c3fef9148561. Kept separate; no change to main, save format, player controls, damage, abilities, bridge collision, hold time, static geometry, campaign or existing 18 chapters/nine sectors/five arcs.

Native Android R3 reported an actual alive enemy at Y=-226.056m, and physical player reached first far bank but no crossing event; [exact report](V44-native-r3-result.md). Prior code44 primary routes 5/6 and separate legacy strict reruns 3/3; three more tracked actual unseeded strict TPP routes all reached chapter18, not a guarantee that every route passes. Code44 diagnostic saved in Git and private archive; no inherited native or physical acceptance.

## Cinder-only supported-edge policy
- Original alive foe fell below -24.8m in controlled real Cinder Main fixture and remained in enemy group: baseline negative control 4/4 reproduced.
- Enable optional enemy edge-steering policy in sector8 only; real ground support ray with predictive braking and tangential movement selected based on actual bridge layout data. Other worlds unchanged. Normal foes may be physically pushed into the void; once below -8m are removed from active AI without loot, objective credit or fake victory. Existing enemy attack/defense and colliders remain.
- Boss-only recovery on the authored safe supported pad if actual void fall occurred, retaining health, guard and objective; localized notice/visual effect. No player teleport. Invalid recovery is explicitly rejected. Boss cannot be counted defeated by recovery.
- Real candidate integration gate 11/11: foe removed with unchanged scrap/progress, guarded boss recovers at (0,.15,-45), HP710 unchanged; normal foe approaching real gap never leaves deck (max z≈3.054, min Y≈0). Native CPU microprobe actual blocked support ray: two 2,000-call windows, p95 about3–4µs enabled vs1µs disabled; not GPU/frame-rate claim.

## Exact Cinder moving bridge trim optimization
Single render batch per existing six trim boxes using local instancing, preserving original geometry/material, same physical body and rails. Only performance profile uses the batch; balanced/quality keep original visible boxes. Exact state color remains independent per bridge.
Local actual software-WebGL matched A-B-B-A static geometry fixture: 48/48 renderer transform/bounds checks in actual backend; 12 paired rendered views max RGB difference1 (quality identical), no pixel exceeds diff8. Performance draw calls 45.25→37.75 (-7.5 mean), primitives exactly6693 unchanged; p50 69.577→68.441ms, p95 137.012→129.644, p99 165.496→151.357; >100ms 5.875→6.5 per42 samples. Mixed software timing, no phone FPS claim. Native dummy rendering server cannot verify MultiMesh transform readback (returns identity even for nonidentity authored transform); actual WebGL verification and separate structure gate 66/66 supplied. Older native fixture 54/78 preserved in evidence, not called a pass.

## Native runner
Actual continuous touch input after real held state, monitor crossing event and objective, release on real far bank, verify stationary physics. Explicit debug-only released state witness from actual mechanism. No artificial pose, save or resource change; performance threshold still 30fps. Exact matching separate runner in tools/android_qa/cinder_continuous. 
Requirements: fresh import, exact existing 75 + two new gates (void and trim), six primary fully unseeded campaign routes, actual independent full WebGL crossing, physical/virtual Android gate independently, no false AAA claim. Previous failures retained and disclosed; final report contains exact measured results.
