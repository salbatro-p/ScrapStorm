extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const FX=preload("res://gameplay/effects.gd")
var checks:=0
var fails:=0
var game
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
func level(bus:String,value:int)->bool:
 var i:=AudioServer.get_bus_index(bus)
 return i>=0 and AudioServer.is_bus_mute(i)==(value==0) and is_equal_approx(AudioServer.get_bus_volume_db(i),linear_to_db(maxf(float(value)/100.0,.001)))
func measure(cap:AudioEffectCapture,voice:AudioStreamPlayer,bus:String)->float:
 voice.stop();await create_timer(.12).timeout
 voice.bus=bus;voice.play();await create_timer(.14).timeout
 cap.clear_buffer();await create_timer(.32).timeout
 var n:=cap.get_frames_available()
 var frames:=cap.get_buffer(n)
 var sum:=0.0
 for sample:Vector2 in frames:sum+=sample.length_squared()*.5
 var rms:=sqrt(sum/maxi(1,n))
 print("RMS ",bus," frames=",n," rms=",rms)
 return rms
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await process_frame
 for bus in ["Effects","Ambience","Cues"]:
  var i:=AudioServer.get_bus_index(bus)
  check(i>0 and AudioServer.get_bus_send(i)=="Master",bus+" real bus to Master")
 check(AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter,"master limiter retained")
 for bus in ["Master","Effects","Ambience","Cues"]:check(level(bus,100),bus+" default legacy level")
 var legacy:=Campaign.new()
 check(legacy.restore({"version":1,"chapter":0,"volume":50,"upgrades":{},"has_checkpoint":false}),"legacy campaign snapshot restores")
 check(legacy.volume==50 and legacy.sfx_volume==100 and legacy.ambience_volume==100 and legacy.cue_volume==100,"old save keeps master and gets independent defaults")
 var invalid:=Campaign.new()
 check(invalid.restore({"version":1,"chapter":0,"sfx_volume":"bad","ambience_volume":-7,"cue_volume":999,"upgrades":{}}) and invalid.sfx_volume==100 and invalid.ambience_volume==0 and invalid.cue_volume==100,"invalid volume values default/clamp")
 var cap:=AudioEffectCapture.new();cap.buffer_length=1.0;AudioServer.add_bus_effect(0,cap)
 # Constant-amplitude calibration signal, not music or game content.
 var data:=PackedByteArray();data.resize(48000*2*2)
 for i in range(96000):data.encode_s16(i*2,int(sin(TAU*400.0*float(i)/48000.0)*6000.0))
 var signal_stream:=AudioStreamWAV.new();signal_stream.format=AudioStreamWAV.FORMAT_16_BITS;signal_stream.mix_rate=48000;signal_stream.data=data
 var voice:=AudioStreamPlayer.new();voice.stream=signal_stream;voice.volume_db=-15;root.add_child(voice)
 for row in [["Effects","sfx_volume"],["Ambience","ambience_volume"],["Cues","cue_volume"]]:
  var bus:String=row[0];var field:String=row[1]
  game.hud.action.emit(field,100)
  var full:=await measure(cap,voice,bus)
  game.hud.action.emit(field,50)
  var half:=await measure(cap,voice,bus)
  check(level(bus,50),bus+" live half volume")
  check(full>.0001 and half/full>.40 and half/full<.60,bus+" actual PCM half/full ratio "+str(half/maxf(.000001,full)))
  game.hud.action.emit(field,0)
  var muted:=await measure(cap,voice,bus)
  check(level(bus,0) and muted<maxf(.00002,full*.01),bus+" actual PCM mute")
  for other in ["Master","Effects","Ambience","Cues"]:
   if other!=bus:check(level(other,100),other+" unaffected by "+bus)
  game.hud.action.emit(field,100)
 voice.stop()
 var world:=Node3D.new();root.add_child(world)
 var fx:=FX.new();world.add_child(fx)
 for key in ["arc","step_0_0","warning","radio","relay","collect","impact","pulse"]:
  check(fx.sound(key,Vector3.ZERO),"real pooled emission "+key)
  var family:String="step" if key.begins_with("step_") else key
  var expected:="Cues" if family in ["warning","radio","relay","collect"] else "Effects"
  var routed:=false
  for row in fx.audio_voices:
   if row.family==family and row.node.bus==expected:routed=true
  check(routed,"correct bus on pooled voice "+family)
 # Reuse exactly same voice across separate families.
 for row in fx.audio_voices:row.node.stop()
 check(fx.sound("warning",Vector3.ZERO) and fx.audio_voices[0].node.bus=="Cues","reuse to cues")
 for row in fx.audio_voices:row.node.stop()
 check(fx.sound("arc",Vector3.ZERO) and fx.audio_voices[0].node.bus=="Effects","reuse back to effects, no stale routing")
 var render_before:float=game.get_viewport().scaling_3d_scale
 game.hud.action.emit("volume",50);game.hud.action.emit("sfx_volume",0);game.hud.action.emit("ambience_volume",50);game.hud.action.emit("cue_volume",100)
 check(level("Master",50) and level("Effects",0) and level("Ambience",50) and level("Cues",100),"independent runtime mix set")
 check(game.get_viewport().scaling_3d_scale==render_before,"volume doesn't reset renderer")
 var reload:=Campaign.new();check(reload.load_settings(),"saved independent settings read back")
 check(reload.volume==50 and reload.sfx_volume==0 and reload.ambience_volume==50 and reload.cue_volume==100,"actual persistent values")
 game.hud.action.emit("new_game",null)
 for _i in 12:await physics_frame
 if game.state=="cinematic":game.hud.action.emit("cinematic_skip",null)
 for _i in 8:await physics_frame
 if game.state=="chapter":game.hud.action.emit("chapter_begin",null)
 for _i in 12:await physics_frame
 check(game.state=="play" and is_instance_valid(game.ambience) and game.ambience.bus=="Ambience" and game.live.is_ancestor_of(game.ambience),"actual loaded world loop routed to ambience")
 game.hud.action.emit("volume",0)
 check(level("Master",0) and level("Effects",0) and level("Ambience",50) and level("Cues",100),"master mute preserves independent values")
 print("AUDIO_MIX_GATE ",checks-fails,"/",checks," failures=",fails)
 # Explicit audio-thread shutdown: stop and detach every fixture stream,
 # then yield actual mixer time before releasing the capture and nodes.
 voice.stop();voice.stream=null
 if is_instance_valid(game.ambience):
  game.ambience.stop();game.ambience.stream=null
 for item in fx.audio_voices:
  if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout
 cap.clear_buffer();AudioServer.remove_bus_effect(0,1)
 await create_timer(.20).timeout
 voice.queue_free();world.queue_free();game.queue_free();game=null
 await process_frame;await process_frame;await create_timer(.35).timeout
 quit(1 if fails else 0)
