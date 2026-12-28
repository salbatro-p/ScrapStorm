extends SceneTree
const FX=preload("res://gameplay/effects.gd")
var n:=0
var fails:Array[String]=[]
var fx
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails.append(label)
func measure(cap:AudioEffectCapture,key:String,pos:Vector3,gain:float)->Dictionary:
 for v in fx.audio_voices:v.node.stop()
 await create_timer(.12).timeout
 cap.clear_buffer()
 fx.sound(key,pos,gain)
 await create_timer(.42).timeout
 var frames:=cap.get_buffer(cap.get_frames_available())
 var energy:=0.;var peak:=0.
 for f:Vector2 in frames:
  energy+=f.length_squared()*.5;peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
 return {"frames":frames.size(),"peak":peak,"rms":sqrt(energy/maxi(1,frames.size()))}
func run()->void:
 var scene:=Node3D.new();root.add_child(scene)
 var cam:=Camera3D.new();scene.add_child(cam);cam.current=true;cam.position=Vector3(0,1.6,0)
 fx=FX.new();scene.add_child(fx)
 var cap:=AudioEffectCapture.new();cap.buffer_length=1.;AudioServer.add_bus_effect(0,cap)
 var rows:Array=[]
 for family in ["heavy","light","spectral"]:
  var key:String="enemy_step_"+str(family)+"_0"
  var near:=await measure(cap,key,Vector3(0,1.6,-2),0.)
  var muffled:=await measure(cap,key,Vector3(0,1.6,-2),-6.)
  var remote:=await measure(cap,key,Vector3(0,1.6,-35),0.)
  rows.append({"family":family,"near":near,"occluded":muffled,"remote":remote,"ratio":muffled.rms/maxf(near.rms,1e-9)})
  check(near.frames>1000 and near.peak>.001 and near.peak<.5,family+" actual nonzero headroom PCM")
  check(muffled.rms/near.rms>.42 and muffled.rms/near.rms<.65,family+" actual occlusion gain about half amplitude")
  check(remote.rms<near.rms*.05,family+" audio outside range effectively inaudible")
 print("ENEMY_FOOTFALL_PCM ",JSON.stringify(rows))
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 scene.queue_free();await process_frame;OS.delay_msec(400);await process_frame
 print("FOOTFALL_PCM_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)
