extends Node3D
## Diagnostic live Godot world views; not gameplay route and no claim of phone
## performance. Actual authored sector and imported new boss asset.
const World=preload("res://world/world.gd")
var world:Node3D;var cam:Camera3D;var profile:="performance";var boss:Node3D
const VIEWS:=[
 [Vector3(0,2.7,55),Vector3(-15,3.8,18)],
 [Vector3(-27,5.1,51),Vector3(-43,4.2,44)],
 [Vector3(-15,1.68,23.7),Vector3(-15,1.12,18.0)],
 [Vector3(-7,4.6,8),Vector3(16,3.2,-16)],
 [Vector3(5,2.7,-43.5),Vector3(0,4.1,-56.8)],
 [Vector3(12.2,2.3,-43.0),Vector3(9,1.85,-51)]
]
func _ready()->void:
 world=World.new();world.graphics_profile=profile;add_child(world);world.build_sector(9)
 var packed:=load("res://assets/characters/palimpsest.glb") as PackedScene
 if packed:
  boss=packed.instantiate() as Node3D;add_child(boss);boss.position=Vector3(9,0,-51)
 cam=Camera3D.new();cam.fov=64;cam.near=.08;cam.far=175;add_child(cam);cam.current=true
 shot(0)
 print("FOUNDRY_VISUAL_BOOT ",JSON.stringify(world.build_report))
func shot(i:int)->void:
 var row:Array=VIEWS[i];cam.position=row[0];cam.look_at(row[1],Vector3.UP)
 print("FOUNDRY_SHOT ",i," ",profile)
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo:return
 var code:int=e.physical_keycode
 if code>=KEY_F1 and code<=KEY_F6:shot(code-KEY_F1)
 elif code==KEY_F10:
  profile="quality" if profile=="performance" else "performance"
  world.set_graphics_profile(profile)
  print("FOUNDRY_PROFILE ",profile)
