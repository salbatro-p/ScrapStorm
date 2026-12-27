extends SceneTree
const FX=preload("res://gameplay/effects.gd")
const Player=preload("res://gameplay/player.gd")
var checks:=0
var failures:=0
var footfalls:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func ticks(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 var scene:=Node3D.new();root.add_child(scene)
 var camera:=Camera3D.new();scene.add_child(camera);camera.current=true;camera.position=Vector3(0,1.6,0)
 var fx:=FX.new();scene.add_child(fx)
 var names:Array[String]=["arc","impact","impact_1","impact_2","guard","pulse","magnet","shield","slow","meteor","shatter","relay","collect","warning","radio"]
 for sector in range(5):
  names.append("ambient_"+str(sector))
  for variant in range(3):names.append("step_%d_%d"%[sector,variant])
 for name in names:
  var wave:AudioStreamWAV=load("res://assets/audio/"+name+".wav")
  check(wave!=null and wave.mix_rate>=24000 and wave.get_length()>=.18 and wave.data.size()>1000,"valid imported PCM "+name)
 check(AudioServer.get_bus_effect_count(0)>=1 and AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter,"master peak protection loaded")
 var capture:=AudioEffectCapture.new();capture.buffer_length=1.0;AudioServer.add_bus_effect(0,capture)
 check(fx.sound("arc",Vector3(0,1.6,-1)),"actual spatial arc emission")
 await create_timer(.36).timeout
 var count:=capture.get_frames_available()
 var frames:=capture.get_buffer(count)
 var rms:=0.0;var peak:=0.0
 for frame:Vector2 in frames:
  peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)));rms+=(frame.x*frame.x+frame.y*frame.y)*.5
 rms=sqrt(rms/maxi(1,frames.size()))
 print("MIX_WITNESS driver=",AudioServer.get_driver_name()," frames=",frames.size()," peak=",peak," rms=",rms)
 # Some headless backends intentionally do not produce PCM: report, not fake.
 if frames.size()>1000:check(peak>0.001 and peak<1.0,"nonzero finite engine mix without clipping")
 else:print("AUDIO_CAPTURE_UNAVAILABLE")
 capture.clear_buffer()
 for key in ["impact","impact","impact","arc","pulse","magnet","shield","slow","meteor","warning","step_0_0","step_0_1"]:
  fx.sound(key,Vector3(1,1.6,-1))
 check(fx.audio_voices.size()<=FX.MAX_AUDIO_VOICES,"bounded spatial voices")
 check(fx.audio_voices.any(func(e):return e.family=="meteor") and fx.audio_voices.any(func(e):return e.family=="warning"),"critical sounds retain pool priority")
 check(not fx.sound("missing_asset",Vector3.ZERO),"missing sound fails explicitly")
 await create_timer(.5).timeout
 var overlap_frames:=capture.get_buffer(capture.get_frames_available())
 var overlap_peak:=0.0
 var overlap_energy:=0.0
 for frame:Vector2 in overlap_frames:
  overlap_peak=maxf(overlap_peak,maxf(absf(frame.x),absf(frame.y)))
  overlap_energy+=frame.length_squared()*.5
 print("OVERLAP_MIX frames=",overlap_frames.size()," peak=",overlap_peak," rms=",sqrt(overlap_energy/maxi(1,overlap_frames.size())))
 check(overlap_frames.size()>1000 and overlap_peak>0.001 and overlap_peak<.92,"actual saturated spatial mix has headroom")
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 var floor:=StaticBody3D.new();floor.collision_layer=1;floor.collision_mask=0
 var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(30,.4,30);shape.shape=box;shape.position.y=-.2;floor.add_child(shape);scene.add_child(floor)
 var p:=Player.new();scene.add_child(p);p.active=true;p.global_position=Vector3.ZERO
 p.footfall.connect(func(_s:bool):footfalls+=1)
 await ticks(10);var start:=p.global_position
 p.touch_move=Vector2(0,-1);await ticks(72)
 var walk_distance:=p.global_position.distance_to(start)
 check(walk_distance>4.0 and footfalls>=2 and footfalls<=4,"walk footsteps based on actual ground displacement")
 p.touch_move=Vector2.ZERO;await ticks(35)
 var before:=footfalls
 p.look(Vector2(100,0));await ticks(30)
 check(footfalls==before,"camera rotation and idle are silent")
 # A wall directly in the movement direction. Wait until the capsule stops.
 p.rotation.y=0.0;p.yaw=0.0
 var w:=StaticBody3D.new();w.collision_layer=1;w.collision_mask=0
 var col:=CollisionShape3D.new();var bounds:=BoxShape3D.new();bounds.size=Vector3(6,3,.35);col.shape=bounds;col.position.y=1.5;w.add_child(col);scene.add_child(w);w.global_position=p.global_position+Vector3(0,0,-.75)
 p.touch_move=Vector2(0,-1);await ticks(30);before=footfalls;var stopped:=p.global_position;await ticks(90)
 check(stopped.distance_to(p.global_position)<.04 and footfalls==before,"running against wall does not play footsteps")
 scene.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("SPATIAL_AUDIO_GATE ",checks-failures,"/",checks," walk_m=",walk_distance," footfalls=",footfalls)
 quit(0 if failures==0 else 1)
