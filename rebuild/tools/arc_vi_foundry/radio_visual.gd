extends Node3D
const Hud=preload("res://ui/hud.gd")
const World=preload("res://world/world.gd")
const Record=preload("res://gameplay/field_record_catalog.gd")
var hud:CanvasLayer;var world:Node3D
func _ready()->void:
 world=World.new();world.graphics_profile="performance";add_child(world);world.build_sector(9);world.set_foundry_cradle_recovered(true)
 var cam:=Camera3D.new();cam.position=Vector3(-31,1.67,38);cam.fov=65;add_child(cam);cam.look_at(Vector3(-35,2.2,34),Vector3.UP);cam.current=true
 hud=Hud.new();add_child(hud);hud.set_touch_controls(true);setup("en",1.0);print("RADIO_VISUAL_BOOT")
func setup(lang:String,remaining:float)->void:
 hud.set_language(lang);hud.show_game();var row:=Record.find("foundry_invalid_form")
 hud.update_hud({"hp":135.0,"max_hp":135.0,"energy":95,"max_energy":100,"scrap":325,"chapter":19,"chapter_title":"الهيكل الثامن عشر" if lang=="ar" else "The Eighteenth Chassis","objective":"اطوِ الدرع واعبر القنوات" if lang=="ar" else "Fold and traverse the maintenance ducts","objective_total":3,"objective_done":0,"sector":"مسبك التكرار" if lang=="ar" else "Iteration Foundry","radio_speaker":row.ar if lang=="ar" else row.title,"radio_line":row.body_ar if lang=="ar" else row.body,"radio_total":12.0,"radio_remaining":remaining*12.0,"unlocks":{"foldframe":true,"thread":true,"slow":true,"meteor":true},"lamp_available":false})
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo:return
 match int(e.physical_keycode):
  KEY_F1:setup("en",1.0);print("RADIO_VISUAL en page1")
  KEY_F2:setup("en",.25);print("RADIO_VISUAL en page2")
  KEY_F3:setup("ar",1.0);print("RADIO_VISUAL ar page1")
  KEY_F4:setup("ar",.25);print("RADIO_VISUAL ar page2")
