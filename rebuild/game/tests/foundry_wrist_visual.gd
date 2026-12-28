extends Node3D
## Actual rendered player cameras in Foundry. Diagnostic spawned at the first
## duct; do not mistake this setup for the normal campaign playthrough.
const Player=preload("res://gameplay/player.gd")
const World=preload("res://world/world.gd")
var actor
var world
var low:=true
func _ready()->void:
 world=World.new();world.graphics_profile="performance";add_child(world);world.build_sector(9)
 actor=Player.new();actor.position=Vector3(-15,.05,24.8);actor.foldframe_unlocked=true;actor.active=true;actor.set_meta("graphics_preset","performance");add_child(actor)
 actor.foldframe.transition_committed.connect(func(v:bool):print("WRIST_COMMIT ",v))
 print("WRIST_VISUAL_BOOT")
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo:return
 var code:int=e.physical_keycode
 match code:
  KEY_F1:
   actor.set_perspective("fpp");print("WRIST_SHOT FPP")
  KEY_F2:
   actor.foldframe.request()
  KEY_F3:
   actor.set_perspective("tpp");print("WRIST_SHOT TPP")
  KEY_F4:
   low=not low;world.set_graphics_profile("performance" if low else "quality");var ok:bool=actor.set_avatar_render_profile(low) and actor.set_gear_render_profile(low);print("WRIST_PROFILE ",low," ",ok)
  KEY_F5:
   actor.touch_move=Vector2(0,-1);print("WRIST_MOVE")
  KEY_F6:
   actor.touch_move=Vector2.ZERO;print("WRIST_STOP ",actor.global_position)
