extends SceneTree
const Main=preload("res://main.tscn")
var n:=0
var fails:Array[String]=[]
var game
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func ticks(count:int)->void:
 for i in count:await physics_frame
func run()->void:
 game=Main.instantiate();root.add_child(game);await ticks(8)
 game._action("new_game");await ticks(8)
 if game.state=="cinematic":game._action("cinematic_skip");await ticks(8)
 if game.state=="chapter":game._action("chapter_begin")
 await ticks(20)
 check(game.state=="play","actual Main scene")
 for foe in get_nodes_in_group("enemy"):foe.queue_free()
 await process_frame
 for voice in game.fx.audio_voices:voice.node.stop()
 var cues:=AudioServer.get_bus_index("Cues")
 var capture:=AudioEffectCapture.new();capture.buffer_length=1.0;AudioServer.add_bus_effect(cues,capture)
 await create_timer(.25).timeout;capture.clear_buffer()
 var wave:AudioStreamWAV=load("res://assets/audio/core_collect.wav")
 check(wave!=null and wave.mix_rate==32000 and wave.data.size()>1000,"actual imported original PCM")
 var amount:int=game.campaign.scrap;var seq:int=game.fx.audio_sequence
 game.fx.loot(game.player.global_position,17,true)
 await ticks(3)
 check(game.campaign.scrap==amount+17 and game.fx.audio_sequence==seq+1,"real Main picks up and emits exactly one sound")
 check(game.fx.audio_voices.any(func(v):return v.family=="core_collect" and v.node.stream==wave and v.node.playing),"exact guardian wave in bounded mixer")
 await create_timer(.23).timeout
 var frames:=capture.get_buffer(capture.get_frames_available());var peak:=0.0;var rms:=0.0
 for frame:Vector2 in frames:
  peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)));rms+=frame.length_squared()*.5
 rms=sqrt(rms/maxi(1,frames.size()))
 print("CORE_PCM frames=",frames.size()," rms=",rms," peak=",peak)
 check(frames.size()>1000 and peak>.0001 and peak<.95 and rms>.00001,"actual spatial PCM no clipping")
 check(game.campaign.scrap==amount+17 and game.fx.audio_sequence==seq+1,"no additional reward or sound")
 check(game.fx.audio_voices.size()<=game.fx.MAX_AUDIO_VOICES,"shared mixer stays bounded")
 AudioServer.remove_bus_effect(cues,AudioServer.get_bus_effect_count(cues)-1)
 game.queue_free();await process_frame;OS.delay_msec(500);await process_frame
 print("GUARDIAN_REWARD_AUDIO_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)
