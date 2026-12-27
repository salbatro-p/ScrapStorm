extends Node
const MAIN=preload("res://main.tscn")
var game:Node
var cam:Camera3D
var pool:Node3D
var origin:Vector3
var initialized:=false
func _ready()->void:
 game=MAIN.instantiate();add_child(game)
 for i in range(8):await get_tree().process_frame
 game.campaign.graphics="balanced";game.campaign.restart();game._start_chapter()
 for i in range(20):await get_tree().process_frame
 game._action("chapter_begin")
 for i in range(10):await get_tree().process_frame
 game.player.global_position=Vector3(0,0.15,24)
 origin=game.player.global_position
 origin.y=0.08
 game.player.avatar.show()
 game.player.first_person_gear.hide()
 game.live.process_mode=Node.PROCESS_MODE_DISABLED
 game.set_process(false)
 game.set_physics_process(false)
 game.set_process_input(false)
 game.set_process_unhandled_input(false)
 game.hud.hide()
 cam=Camera3D.new();add_child(cam);cam.fov=60;cam.current=true
 pool=game.fx.signal_vfx
 pool.set_process(false)
 initialized=true
 select(0)
func select(n:int)->void:
 pool._process(10.0)
 game.fx.update_magnetic_tether(Vector3.ZERO,Vector3.ZERO,false)
 if is_instance_valid(game._shield_mesh):game._shield_mesh.hide()
 cam.global_position=origin+Vector3(6.4,8.5,6.2)
 cam.look_at(origin)
 var label:="baseline"
 if n==1:
  pool.arc(origin+Vector3(.36,1.28,0),origin+Vector3(2.6,1.35,-3),Color("#ffc46c"))
  pool._process(.035);label="arc"
 elif n>=2 and n<=6:
  var tags:=[ "pulse","magnet","shield","slow","meteor"]
  var colors:=[Color("#ffcd84"),Color("#40ffe0"),Color("#63b6ff"),Color("#d49dff"),Color("#ff844d")]
  label=tags[n-2]
  pool.wave(origin,5.2,colors[n-2],label,1.0)
  pool._process(.35)
 elif n==7:
  game._show_shield()
  game._shield_mesh.show()
  game._shield_mesh.material_override.set_shader_parameter("charge",.85)
  game._shield_mesh.material_override.set_shader_parameter("hit_flash",.3)
  cam.global_position=origin+Vector3(3.0,2.8,4.5)
  cam.look_at(origin+Vector3.UP*.9)
  label="shield_shell"
 elif n==8:
  game.fx.update_magnetic_tether(origin+Vector3(.4,1.25,0),origin+Vector3(2.6,1.2,-3),true)
  cam.global_position=origin+Vector3(3.8,3.7,5.2)
  cam.look_at(origin+Vector3(1.0,.6,-1.2))
  label="magnetic_tether"
 print("VFX_FIXTURE_STATE ",label)
func _input(e:InputEvent)->void:
 if initialized and e is InputEventKey and e.pressed and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_8:
  select(e.physical_keycode-KEY_0)
