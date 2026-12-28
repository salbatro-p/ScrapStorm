# v22.11 — story integrity and the reply (QA candidate)
 
This successor builds on verified v22.10 code50. It does not introduce another combat power, alter damage/difficulty, or change save schema. Previous source, APK and story checkpoints are preserved.

## Verified checkpoint semantics
Some story transitions previously ignored the return value of the already staged-and-verified save writer. The campaign now commits explicitly enumerated story steps: new story, normal advance with +12 completion reward, seven decisions, and six new-arc starts. It captures the exact mutable live story state (including mission progress, elapsed time and one-time rewards), attempts the existing verified writer, and rolls back if storage reports failure. No falsely committed reward, decision or next chapter. The title/menu/ending/play UI returns to its original state on a visible bilingual notice. Other action inputs cannot bypass the failure screen.
 
The existing staged write remains intact: verify bytes and snapshot, preserve last valid backup, then rename. This is application-level consistency, not a claim that Godot provides Android native fsync guarantees or power-loss certification.
 
Continue and downed retry also refuse to proceed if neither primary nor previous checkpoint can be validated. At startup existing unreadable checkpoint artifacts show a localized notice and Continue remains available for retry. An explicitly confirmed new story first preserves existing unreadable checkpoint bytes locally using content-addressed, verified staged copies, never promotes an unfinished stage. Conflicting archive files, directories, and oversized non-checkpoint files block unsafe replacement. A valid backup can be read without modifying the invalid primary. All these tests use disposable QA profiles only.
 
Primary references:
- [Godot FileAccess](https://docs.godotengine.org/en/4.6/classes/class_fileaccess.html)
- [Godot DirAccess](https://docs.godotengine.org/en/4.5/classes/class_diraccess.html)
- [Android AtomicFile pattern](https://developer.android.com/reference/android/util/AtomicFile?authuser=471)
 
## Original reply epilogue
After a **successful** saved Orison choice, the actual chamber presents an authored short cinematic. The shared reply reveals seven signal sections and a square signature; the quiet interval concentrates its response in a narrower two-bar listening lens. Distinct compositions and original bilingual captions, using the real scene camera and Saqr. No new combat power, borrowed film artwork, music or prerecorded commercial asset. Reduced motion uses a static camera, five seconds instead of nine; normal Skip and Android Back return directly to the review. The successful decision is persisted before the cinematic; loading a completed checkpoint returns to its review without a mandatory replay.
 
The signal uses one 566-triangle authored translucent surface, no collisions or realtime lights. A first rendering was rejected because the final framing clipped the ring; the second authored matched scene shows the entire ring and Saqr in the opening composition. Actual renderer fixtures are scoped as visual setups, not human gameplay.
 
Two original non-musical filtered-noise communication cues are generated deterministically (4.55s each, stereo 48 kHz, no melodic material). An always-active root audio player routes the cue through the existing Cues bus during the paused game world. Skip fades and releases the stream; simulated focus loss/resume pauses/restores it. Existing music is not fetched or reproduced.
 
## Local gates
- 234/234 story transaction cases and exact rollback / retry / duplicate / reward evidence; actual pending-directory collisions in 15 action cases.
- 46/46 actual Main UI transitions, plus 40/40 separate filesystem edge tests, 15/15 actual corrupt-load recovery, 500/500 bilingual notice layout/input.
- Actual final fight + deliberate save error and alternate decision testing at EN Normal/FPP and AR Hard/TPP: genuine combat and authenticated ending route; normal skip and reduced-motion natural finish verified.
- 3,406/3,406 native camera/mesh/presentation checks including actual chamber colliders and blocked negative controls; 24/24 actual WebGL images per art revision, second revision reviewed.
- 22/22 actual engine PCM checks including two choice cues, Cues volume zero, simulated focus interruption, fade and no lingering playback.
 
All local renderer and native results are software/engine QA. Physical-phone full-storage, thermal/battery, human gameplay and Samsung acceptance are not inferred.
