extends Node3D
const World=preload("res://world/world.gd")
var world:Node3D;var cam:Camera3D;var profile:="performance"
const VIEWS:=[
 [Vector3(-22,2.15,42),Vector3(-35,2.1,34)],
 [Vector3(-31,1.67,38),Vector3(-35,2.2,34)],
 [Vector3(-31,1.67,38),Vector3(-35,2.2,34)],
 [Vector3(-30,2.2,28),Vector3(-35,2.0,34)],
 [Vector3(-28,3.3,45),Vector3(-35,2.2,34)],
 [Vector3(-31,1.62,34.1),Vector3(-35,2.15,34)]
]
func _ready()->void:
 world=World.new();world.graphics_profile=profile;add_child(world);world.build_sector(9)
 cam=Camera3D.new();cam.fov=65;cam.near=.08;cam.far=175;add_child(cam);cam.current=true
 shot(0);print("CRADLE_WORLD_BOOT ",JSON.stringify(world.build_report))
func shot(i:int)->void:
 var row:Array=VIEWS[i];cam.position=row[0];cam.look_at(row[1],Vector3.UP);world.set_foundry_cradle_recovered(i>=2)
 print("CRADLE_WORLD_SHOT ",i," ",profile)
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo:return
 var code:int=e.physical_keycode
 if code>=KEY_F1 and code<=KEY_F6:shot(code-KEY_F1)
 elif code==KEY_F10:profile="quality" if profile=="performance" else "performance";world.set_graphics_profile(profile);print("CRADLE_WORLD_PROFILE ",profile)
