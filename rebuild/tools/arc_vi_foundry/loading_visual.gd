extends Node
const Hud=preload("res://ui/hud.gd")
var hud:CanvasLayer
func _ready()->void:
 hud=Hud.new();add_child(hud);hud.set_touch_controls(true);hud.show_loading(9);print("LOADING_VISUAL_BOOT")
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo:return
 match int(e.physical_keycode):
  KEY_F1:hud.set_language("en");hud.show_loading(9);print("LOADING_VISUAL en preparation")
  KEY_F2:hud.mark_loading_built();print("LOADING_VISUAL en renderer")
  KEY_F3:hud.set_language("ar");hud.show_loading(9);print("LOADING_VISUAL ar preparation")
  KEY_F4:hud.mark_loading_built();print("LOADING_VISUAL ar renderer")
