extends SceneTree
const Main=preload("res://main.tscn")
const Enemy=preload("res://gameplay/enemy.gd")
const Catalog=preload("res://gameplay/enemy_catalog.gd")
var n:=0
var fails:Array[String]=[]
var game
var capture:AudioEffectCapture
var bus:int
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func ticks(n_:int)->void:
 for j in n_:await physics_frame
func active(source:int)->Dictionary:
 for v:Dictionary in game.fx.audio_voices:
  if v.family=="enemy_warning" and int(v.get("owner_id",0))==source and v.node.playing:return v
 return {}
func measure(label:String)->Vector2:
 var frames:=capture.get_buffer(capture.get_frames_available())
 var peak:=0.0;var rms:=0.0
 for frame:Vector2 in frames:
  peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)));rms+=frame.length_squared()*.5
 rms=sqrt(rms/maxi(1,frames.size()))
 print("CUE_PCM ",label," frames=",frames.size()," rms=",rms," peak=",peak)
 check(frames.size()>1000,label+" actual captured PCM")
 return Vector2(peak,rms)
func kill_existing()->void:
 for foe in get_nodes_in_group("enemy"):
  foe.set_physics_process(false);foe.queue_free()
 await process_frame
func run()->void:
 game=Main.instantiate();root.add_child(game);await ticks(8)
 game._action("new_game");await ticks(8)
 if game.state=="cinematic":game._action("cinematic_skip");await ticks(8)
 if game.state=="chapter":game._action("chapter_begin")
 await ticks(20)
 check(game.state=="play","real production gameplay")
 await kill_existing()
 bus=AudioServer.get_bus_index("Cues")
 capture=AudioEffectCapture.new();capture.buffer_length=1.0
 AudioServer.add_bus_effect(bus,capture)
 # Turn off unrelated previously queued cues, but leave actual bus mix active.
 for v:Dictionary in game.fx.audio_voices:v.node.stop()
 var actor_by_style:Dictionary={}
 var rows:=[["erased","melee",0],["patrol","pulse",0],["beast","charge",0],["rust","shock",0]]
 for i in rows.size():
  var row:Array=rows[i]
  var foe:ScrapEnemy=game._spawn_enemy(row[0],game.player.global_position+Vector3(0,0,-(2.3+i*.35)))
  foe.set_physics_process(false);actor_by_style[row[1]]=foe
  await ticks(2)
  var stream:AudioStreamWAV=load("res://assets/audio/attack_warn_"+row[1]+".wav")
  check(stream!=null and stream.data.size()>1000 and stream.mix_rate>=24000 and stream.get_length()<.60,row[1]+" valid short original PCM")
  var seq:int=game.fx.audio_sequence;var rng_state:int=game.fx.audio_rng.state
  capture.clear_buffer()
  foe._begin_attack(Catalog.get_profile(row[0]).attacks[row[2]],Vector3.FORWARD)
  var voice:=active(foe.get_instance_id())
  check(not voice.is_empty() and voice.node.stream==stream,row[1]+" actual main wiring / exact asset")
  check(game.fx.audio_sequence==seq+1,row[1]+" emits once at committed windup")
  check(game.fx.audio_rng.state==rng_state,row[1]+" preserves existing sound RNG")
  if not voice.is_empty():
   check(voice.node.bus==&"Cues" and voice.node.pitch_scale==1.0 and voice.node.global_position.distance_to(foe.global_position)<3.0,row[1]+" spatial Cues routing")
  await create_timer(.16).timeout
  var pcm:=measure(row[1])
  check(pcm.x>.0001 and pcm.x<.95 and pcm.y>.00001,row[1]+" measurable non-clipping audible cue")
  check(game.fx.audio_sequence==seq+1,row[1]+" no duplicate per frame")
  foe.stagger(.5)
  check(active(foe.get_instance_id()).is_empty(),row[1]+" stagger cancels the owned cue")
  await create_timer(.08).timeout
  capture.clear_buffer()
 var a:ScrapEnemy=actor_by_style.melee;var b:ScrapEnemy=actor_by_style.pulse;var c:ScrapEnemy=actor_by_style.charge
 a._begin_attack(Catalog.get_profile("erased").attacks[0],Vector3.FORWARD)
 b._begin_attack(Catalog.get_profile("patrol").attacks[0],Vector3.FORWARD)
 c._begin_attack(Catalog.get_profile("beast").attacks[0],Vector3.FORWARD)
 check(active(a.get_instance_id()).is_empty() and not active(b.get_instance_id()).is_empty() and not active(c.get_instance_id()).is_empty(),"bounded two simultaneous warning voices")
 a._clear_telegraph()
 check(not active(b.get_instance_id()).is_empty() and not active(c.get_instance_id()).is_empty(),"stale owner cannot stop recycled source")
 b._commit_attack()
 check(active(b.get_instance_id()).is_empty() and not active(c.get_instance_id()).is_empty(),"commit stops only own cue")
 var cid:=c.get_instance_id();c.queue_free();await process_frame
 check(active(cid).is_empty(),"actor removal stops warning")
 # Signature bosses retain their existing dedicated cues, not duplicated.
 var boss:ScrapEnemy=game._spawn_enemy("gyrekeeper",game.player.global_position+Vector3(0,0,-5))
 boss.set_physics_process(false);await ticks(2)
 var seq:int=game.fx.audio_sequence
 boss._begin_attack(Catalog.get_profile("gyrekeeper").attacks[0],Vector3.FORWARD)
 check(game.fx.audio_sequence==seq and is_instance_valid(boss._sweep_voice) and boss._sweep_voice.playing,"piston keeps existing signature only")
 boss._clear_telegraph()
 # Real pause: no repeated warning on resume; playback cursor is paused.
 a._begin_attack(Catalog.get_profile("erased").attacks[0],Vector3.FORWARD)
 var v:=active(a.get_instance_id());seq=game.fx.audio_sequence
 game._action("pause");await ticks(3)
 check(game.state=="pause" and not v.is_empty() and v.node.stream_paused,"pause suspends active pooled cue")
 await create_timer(.06).timeout;capture.clear_buffer();await create_timer(.12).timeout
 var pcm:=measure("pause")
 check(pcm.x<.001,"paused Cues bus silent")
 game._action("resume");await ticks(2)
 check(game.fx.audio_sequence==seq and a._generic_warning_active,"resume does not replay warning")
 a._clear_telegraph()
 # Measure real master output with unrelated buses temporarily muted.
 var old_mutes:Dictionary={}
 for i in AudioServer.bus_count:
  old_mutes[i]=AudioServer.is_bus_mute(i)
  if i!=0 and i!=bus:AudioServer.set_bus_mute(i,true)
 var master_capture:=AudioEffectCapture.new();master_capture.buffer_length=1.0
 AudioServer.add_bus_effect(0,master_capture)
 var old_capture:=capture;capture=master_capture
 AudioServer.set_bus_mute(bus,false)
 await create_timer(.1).timeout;capture.clear_buffer()
 a._begin_attack(Catalog.get_profile("erased").attacks[0],Vector3.FORWARD)
 await create_timer(.18).timeout
 var audible:=measure("master_cues_on")
 a._clear_telegraph();await create_timer(.1).timeout
 AudioServer.set_bus_mute(bus,true)
 # Allow the mix thread and master limiter to drain previously queued PCM.
 # Measure only the new, muted attack, not the prior unmuted tail.
 await create_timer(.30).timeout
 capture.clear_buffer()
 a._begin_attack(Catalog.get_profile("erased").attacks[0],Vector3.FORWARD)
 await create_timer(.18).timeout
 var muted:=measure("master_cues_off")
 check(audible.x>.0001 and muted.x<.001 and muted.x<audible.x*.1,"user Cues mute actually suppresses this warning in master output")
 a._clear_telegraph()
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 capture=old_capture
 for i in old_mutes:AudioServer.set_bus_mute(i,old_mutes[i])
 check(not game.fx.enemy_warning("unknown",Vector3.ZERO,1) and not game.fx.enemy_warning("charge",Vector3.ZERO,0),"invalid cue excluded")
 check(game.fx.audio_voices.size()<=game.fx.MAX_AUDIO_VOICES,"global bounded pool unchanged")
 AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
 game.queue_free();await process_frame;OS.delay_msec(500);await process_frame
 print("ENEMY_ATTACK_AUDIO_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)
