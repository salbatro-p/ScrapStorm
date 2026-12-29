extends SceneTree
## Real pooled spatial playback and PCM capture, not a speaker/phone listening test.
const FX=preload("res://gameplay/effects.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func rms(cap:AudioEffectCapture)->float:
 var frames:=cap.get_buffer(cap.get_frames_available())
 var sum:=0.0
 for sample:Vector2 in frames:sum+=sample.length_squared()*.5
 return sqrt(sum/maxi(1,frames.size()))
func run()->void:
 var world:=Node3D.new();root.add_child(world)
 var listener:=Camera3D.new();world.add_child(listener);listener.current=true
 var fx:=FX.new();world.add_child(fx)
 var bus:=AudioServer.get_bus_index("Effects");ck(bus>0,"real Effects bus")
 var cap:=AudioEffectCapture.new();cap.buffer_length=1.2;AudioServer.add_bus_effect(0,cap)
 await create_timer(.20).timeout
 var signatures:Dictionary={}
 for key:String in ["servo_jam","cascade_charge","cascade_link"]:
  var path:="res://assets/audio/"+key+".wav"
  var sound:=load(path) as AudioStreamWAV
  ck(is_instance_valid(sound) and sound.mix_rate==32000,"original 32kHz clip "+key)
  signatures[FileAccess.get_sha256(path)]=true
  cap.clear_buffer()
  ck(fx.sound(key,Vector3(0,0,-1)),"actual pooled sound "+key)
  var routed:=false
  for voice in fx.audio_voices:
   if voice.family==key and voice.node.bus=="Effects" and voice.node.playing:routed=true
  ck(routed,"spatial effect voice and correct bus "+key)
  await create_timer(.75).timeout
  var full:=rms(cap)
  ck(full>.0001 and full<.25,"measured nonzero bounded PCM "+key+" "+str(full))
  AudioServer.set_bus_mute(bus,true);cap.clear_buffer();fx.sound(key,Vector3(0,0,-1));await create_timer(.75).timeout
  var muted:=rms(cap)
  ck(muted<maxf(.00003,full*.015),"actual mixer mute "+key+" "+str(muted))
  AudioServer.set_bus_mute(bus,false)
 ck(signatures.size()==3,"three different original waveforms")
 for i in fx.audio_voices:i.node.stop();i.node.stream=null
 await create_timer(.15).timeout
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 world.queue_free();await process_frame;await create_timer(.2).timeout
 print("REFORGE_MODULE_AUDIO ",checks-failures,"/",checks)
 quit(1 if failures else 0)
