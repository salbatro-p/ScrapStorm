extends SceneTree
## Engine-native spatial audio and cancellation gate. Isolated boss fixture.
const Main=preload("res://main.tscn")
const Enemy=preload("res://gameplay/enemy.gd")
var game
var boss:ScrapEnemy
var capture:AudioEffectCapture
var checks:=0
var fails:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func _initialize()->void:call_deferred("run")
func mix(label:String)->Dictionary:
 var frames:=capture.get_buffer(capture.get_frames_available())
 var peak:=0.0;var energy:=0.0
 for frame:Vector2 in frames:
  peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)));energy+=frame.length_squared()*.5
 var stats:Dictionary={"frames":frames.size(),"peak":peak,"rms":sqrt(energy/maxi(1,frames.size()))}
 print("TIDE_AUDIO_MIX ",label," ",JSON.stringify(stats))
 return stats
func start()->void:
 boss._enter_seek();boss._begin_attack(boss._profile.attacks[0],Vector3.RIGHT)
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await ticks(8)
 game.campaign.restore({"version":1,"chapter":13,"ending":"awaken","afterlight_decision":"transmit","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game._start_chapter();await ticks(8);game._action("chapter_begin");await ticks(6)
 boss=game.active_boss;boss.set_physics_process(false);game.ambience.stop();game.ambience.volume_db=-80.0
 game.player.global_position=Vector3(0,.16,-26);game.player.velocity=Vector3.ZERO
 boss.global_position=Vector3(0,.16,-36);boss.velocity=Vector3.ZERO;await ticks(5)
 var warning:AudioStreamWAV=load(Enemy.TIDE_CHARGE_AUDIO);var sweep:AudioStreamWAV=load(Enemy.TIDE_SWEEP_AUDIO)
 check(warning!=null and absf(warning.get_length()-1.48)<.002 and warning.mix_rate==32000,"warning PCM matches authored timing")
 check(sweep!=null and absf(sweep.get_length()-1.05)<.002 and sweep.mix_rate==32000,"sweep PCM matches authored timing")
 check(warning.data!=sweep.data,"distinct warning and active sounds")
 capture=AudioEffectCapture.new();capture.buffer_length=2.0;AudioServer.add_bus_effect(0,capture)
 start();boss.set_physics_process(true);await ticks(3)
 check(boss._sweep_voice.playing and boss._sweep_voice.stream.resource_path==Enemy.TIDE_CHARGE_AUDIO,"warning starts from actual state")
 await create_timer(.45).timeout;var a:=mix("warning")
 check(a.frames>1000 and a.peak>.001 and a.peak<.92,"actual spatial warning nonzero with headroom")
 boss.apply_slow(.8,.45);await ticks(3)
 check(absf(boss._sweep_voice.pitch_scale-.45)<.01,"sound follows local Chronometer time")
 game._action("pause");await process_frame;await process_frame
 var at:=boss._sweep_voice.get_playback_position()
 await create_timer(.3).timeout
 check(boss._sweep_voice.stream_paused and absf(boss._sweep_voice.get_playback_position()-at)<.06,"paused simulation freezes spatial audio")
 game._action("resume");await ticks(4)
 check(not boss._sweep_voice.stream_paused and boss._sweep_voice.playing,"warning resumes")
 capture.clear_buffer()
 for i in range(260):
  if boss.state==Enemy.State.ACTIVE:break
  await physics_frame
 check(boss.state==Enemy.State.ACTIVE and boss._sweep_voice.stream.resource_path==Enemy.TIDE_SWEEP_AUDIO and boss._sweep_voice.playing,"actual active state switches to sweep sound")
 capture.clear_buffer();await create_timer(.36).timeout;var b:=mix("active")
 check(b.frames>1000 and b.peak>.001 and b.peak<.92,"actual spatial attack mix with headroom")
 boss.stagger(.5);await process_frame
 check(not boss._sweep_voice.playing and not boss._sweep_core.visible,"stagger cancels sound and beam together")
 boss.set_physics_process(false);await create_timer(.14).timeout;capture.clear_buffer();await create_timer(.3).timeout;var c:=mix("cancelled")
 check(c.frames>1000 and c.rms<.002,"cancelled warning has no lingering audible energy")
 boss.configure("tidewarden",game.player);await ticks(3)
 check(boss.find_children("TideSweepCore","MeshInstance3D",true,false).size()==1 and boss.find_children("TideSignatureVoice","AudioStreamPlayer3D",true,false).size()==1,"reconfigure releases previous beam and voice")
 boss.configure("patrol",game.player);await ticks(3)
 check(boss.find_children("TideSweepCore","MeshInstance3D",true,false).is_empty() and boss.find_children("TideSignatureVoice","AudioStreamPlayer3D",true,false).is_empty(),"ordinary patrol has no residual signature")
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame
 print("TIDE_AUDIO_GATE ",checks-fails,"/",checks)
 quit(1 if fails else 0)
