extends SceneTree
const Main=preload("res://main.tscn")
var n:=0
var fails:Array[String]=[]
var game:Node
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",l)
 if not ok:fails.append(l)
func measure(cap:AudioEffectCapture)->Dictionary:
 var frames:=cap.get_buffer(cap.get_frames_available())
 var peak:=0.0;var energy:=0.0
 for frame:Vector2 in frames:
  peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)));energy+=frame.length_squared()*.5
 return {"frames":frames.size(),"peak":peak,"rms":sqrt(energy/maxi(1,frames.size()))}
func run()->void:
 game=Main.instantiate();root.add_child(game);await process_frame
 var s={"version":1,"chapter":21,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","foundry_decision":"keep_templates","has_checkpoint":true,"upgrades":{},"graphics":"performance","sfx_volume":0,"ambience_volume":0,"cue_volume":100,"volume":100}
 check(game.campaign.restore(s),"isolated authored final chamber fixture")
 game._start_chapter()
 for i in 100:
  if game.state=="chapter":break
  await process_frame
 check(game.state=="chapter","actual final chamber loaded")
 var cap:=AudioEffectCapture.new();cap.buffer_length=1.0;AudioServer.add_bus_effect(0,cap)
 for variant in [{"choice":"all_voices","volume":100},{"choice":"quiet_interval","volume":100},{"choice":"quiet_interval","volume":0}]:
  game.campaign.orison_decision=variant.choice;game.campaign.cue_volume=variant.volume
  game._apply_audio_preferences()
  cap.clear_buffer()
  game._start_cinematic("orison_reply")
  check(game.state=="cinematic" and is_instance_valid(game.reply_audio) and game.reply_audio.playing and game.reply_audio.bus==&"Cues","actual active root cinematic voice")
  var want:="orison_reply_quiet.wav" if variant.choice=="quiet_interval" else "orison_reply_public.wav"
  check(game.reply_audio.stream.resource_path.ends_with(want),"correct original choice cue")
  await create_timer(.72).timeout
  var mix:=measure(cap);print("ORISON_REPLY_AUDIO_CAPTURE ",JSON.stringify({"choice":variant.choice,"volume":variant.volume,"mix":mix}))
  check(mix.frames>1000,"actual mixer PCM frames")
  if variant.volume>0:check(mix.peak>.002 and mix.peak<.85 and mix.rms>.0005,"actual audible bounded cue")
  else:check(mix.peak<.001,"Cues slider zero silences actual PCM")
  if variant.choice=="all_voices":
   game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
   await create_timer(.20).timeout;cap.clear_buffer();await create_timer(.22).timeout
   check(game.reply_audio.stream_paused and measure(cap).peak<.001,"simulated focus loss actually pauses cue")
   game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
   cap.clear_buffer();await create_timer(.35).timeout
   check(not game.reply_audio.stream_paused and measure(cap).peak>.001,"simulated focus regain restores actual signal")
  game.hud.action.emit("cinematic_skip",null);await create_timer(.32).timeout
  check(game.state=="ending_done" and game.reply_audio==null,"actual skip clears active audio")
  cap.clear_buffer();await create_timer(.20).timeout
  var tail:=measure(cap);check(tail.frames>1000 and tail.peak<.001,"no lingering cue after fade")
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 game._menu();await create_timer(.2).timeout;game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("ORISON_REPLY_AUDIO_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails));quit(1 if fails else 0)
