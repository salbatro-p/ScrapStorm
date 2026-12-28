extends SceneTree
const FX=preload("res://gameplay/effects.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var fx:=FX.new();root.add_child(fx);var at:=Vector3(0,1,-2)
 for key in ["arc","pulse","shield","magnet","slow","guard","thread","forge"]:fx.sound(key,at)
 fx.enemy_warning("charge",at,11);fx.enemy_warning("shock",at,12)
 var before:int=fx.audio_sequence
 var denied:=not fx.sound("core_collect",at)
 var both:=fx.audio_voices.any(func(v):return v.family=="enemy_warning" and v.owner_id==11 and v.node.playing) and fx.audio_voices.any(func(v):return v.family=="enemy_warning" and v.owner_id==12 and v.node.playing)
 var valid:=denied and both and before==fx.audio_sequence and fx.audio_voices.size()==FX.MAX_AUDIO_VOICES
 print("REWARD_PRIORITY_GATE ",4 if valid else 0,"/4 denied=",denied," both=",both," sequence_unchanged=",before==fx.audio_sequence," voices=",fx.audio_voices.size())
 fx.queue_free();await process_frame;OS.delay_msec(350);await process_frame
 quit(0 if valid else 1)
