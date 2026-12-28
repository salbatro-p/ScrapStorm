extends "res://tests/enemy_behavior_test.gd"
const FX=preload("res://gameplay/effects.gd")
var events:Array[Dictionary]=[]
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 var camera:=Camera3D.new();_world.add_child(camera);camera.current=true;camera.position=Vector3(0,1.6,0)
 var fx=FX.new();_world.add_child(fx)
 # Actual imported PCM, timbral families, bounded spatial playback and bus routing.
 for family in ["heavy","light","spectral"]:
  for i in 3:
   var stream:AudioStreamWAV=load("res://assets/audio/enemy_step_%s_%d.wav"%[family,i])
   _check(stream!=null and stream.mix_rate==24000 and stream.get_length()>=.18 and stream.data.size()>1000,"valid original enemy Foley "+family+str(i))
 for role in ["erased","rust","silence"]:
  await _reset(Vector3(0,0,-10))
  _player.set_meta("graphics_preset","quality")
  var e:=_enemy(role,Vector3(0,.015,4));events.clear()
  e.footfall.connect(func(family:String,variant:int,at:Vector3,occluded:bool):
   var clip:=String(e._animation_clip)
   var phase:=fposmod(e._animation.current_animation_position/maxf(e._animation.current_animation_length,.01),1.)
   var distance:=minf(minf(phase,1.-phase),absf(phase-.5))
   events.append({"family":family,"variant":variant,"ground":e.is_on_floor(),"state":e.state,"clip":clip,"phase_distance":distance,"at":at.distance_to(e.global_position),"occluded":occluded})
   fx.sound("enemy_step_%s_%d"%[family,variant],at,-6.0 if occluded else 0.0)
  )
  if role=="silence":
   # Silence starts its preferred ranged behavior early. Extend audible pursuit
   # by actual collision-resolved movement of the mock target, not teleporting.
   for i in 420:
    await physics_frame
    if e.global_position.distance_to(_player.global_position)<11.5 and e.state==Enemy.State.SEEK:
     _player.velocity=Vector3(0,0,-1.4);_player.move_and_slide()
   _player.velocity=Vector3.ZERO
  else:await _ticks(260)
  var expected:="light" if role=="erased" else ("heavy" if role=="rust" else "spectral")
  _check(events.size()>=3,role+" actual movement triggers spatial steps")
  var safe:=true;var synchronized:=true;var variants:Dictionary={}
  for row in events:
   safe=safe and row.family==expected and row.ground and row.state==Enemy.State.SEEK and row.at<.15
   if row.clip=="StrideRun":synchronized=synchronized and row.phase_distance<.16
   variants[row.variant]=true
  _check(safe,role+" role-specific footfalls only while grounded and seeking")
  _check(synchronized,role+" contact events near actual planted phase")
  _check(variants.size()>=2,role+" variation not identical repeating clip")
  var before:=events.size();paused=true
  for i in 30:await process_frame
  _check(events.size()==before,role+" pause suppresses new footsteps")
  paused=false
  print("FOE_FOOTFALL_METRIC ",JSON.stringify({"role":role,"events":events.size(),"variants":variants.size(),"max_phase_delta":events.map(func(r):return r.phase_distance).max()}))
 # No hover-drone footsteps; no treadmill sound while truly enclosed.
 await _reset(Vector3(0,0,-10));var drone:=_enemy("patrol",Vector3(0,.015,4));var drone_count:=[0]
 drone.footfall.connect(func(a,b,c,d):drone_count[0]+=1)
 await _ticks(180);_check(drone_count[0]==0,"hover drone does not emit false footfalls")
 await _reset(Vector3(8,0,0));var half:=.8
 for x in [-half,half]:_static_box(Vector3(x,3,0),Vector3(.4,6,2))
 for z in [-half,half]:_static_box(Vector3(0,3,z),Vector3(2,6,.4))
 var blocked:=_enemy("erased",Vector3(0,.015,0));var blocked_count:=[0]
 blocked.footfall.connect(func(a,b,c,d):blocked_count[0]+=1)
 await _ticks(240);var b0:int=blocked_count[0];await _ticks(180)
 _check(blocked_count[0]==b0,"no continuing sound from stationary blocked enemy")
 # Pool priority: enemy steps cannot steal an occupied alert voice.
 for v in fx.audio_voices:v.node.stop()
 fx.queue_free();await process_frame;fx=FX.new();_world.add_child(fx)
 for i in 4:
  fx.sound("warning",Vector3(i,0,-1));fx.sound("meteor",Vector3(i,0,-1));fx.sound("arc",Vector3(i,0,-1));fx.sound("shield",Vector3(i,0,-1))
 _check(fx.audio_voices.size()==8,"existing max eight priority voices")
 var before_seq:int=fx.audio_sequence
 _check(not fx.sound("enemy_step_heavy_0",Vector3(1,0,-1)) and fx.audio_sequence==before_seq,"enemy step cannot preempt higher-priority cues")
 for v in fx.audio_voices:v.node.stop()
 _check(fx.sound("enemy_step_spectral_0",Vector3(0,0,-2),-6.),"pooled occluded audio accepted")
 var used:Dictionary={}
 for v in fx.audio_voices:
  if v.family=="enemy_step" and v.sequence==fx.audio_sequence:used=v
 _check(not used.is_empty() and used.node.bus==&"Effects" and used.node.max_distance==15.0 and absf(used.node.volume_db+21.)<.001,"positional bus and occlusion gain correct")
 fx.sound("enemy_step_light_0",Vector3(0,0,-2));fx.sound("enemy_step_heavy_1",Vector3(0,0,-2))
 var active:=0
 for v in fx.audio_voices:
  if v.family=="enemy_step" and v.node.playing:active+=1
 _check(active<=2,"maximum two active enemy step voices")
 await _reset();_world.queue_free();await process_frame;OS.delay_msec(600);await process_frame
 print("ENEMY_FOOTFALL_GATE ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
