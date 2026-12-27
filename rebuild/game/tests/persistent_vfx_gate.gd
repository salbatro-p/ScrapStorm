extends SceneTree
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func ticks(n:int)->void:
 for i in n:await physics_frame
func _initialize()->void:call_deferred("run")
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 game.campaign.restart();game._start_chapter();await ticks(6);game._action("chapter_begin");await ticks(5)
 var tether:MeshInstance3D=game.fx.magnetic_tether
 check(not tether.visible and tether.mesh is CylinderMesh,"persistent tether allocated once and initially hidden")
 game.fx.update_magnetic_tether(Vector3(0,1,0),Vector3(0,4,0),true)
 check(tether.visible and tether.global_position==Vector3(0,2.5,0) and is_equal_approx(tether.global_basis.y.length(),3.0),"vertical tether reaches measured endpoints")
 game.fx.update_magnetic_tether(Vector3.ZERO,Vector3.ZERO,true)
 check(not tether.visible,"degenerate tether hidden")
 var cache:Node3D
 for n in get_nodes_in_group("destructible"):
  if bool(n.get_meta("is_salvage_cache",false)):cache=n;break
 check(is_instance_valid(cache),"actual salvage cache")
 game.player.global_position=cache.global_position+Vector3(0,0,2.2);await ticks(3)
 game._damage_target(cache,999.0,cache.global_position+Vector3.UP);await ticks(18)
 game._action("magnet");await ticks(30)
 check(is_instance_valid(game.held_debris) and tether.visible,"actual physical magnet shows tether")
 if is_instance_valid(game.held_debris):
  var from:Vector3=game.player.global_position+Vector3.UP*1.28+game.player.global_basis.x*.36
  var to:Vector3=game.held_debris.global_position
  check(tether.global_position.distance_to((from+to)*.5)<.4,"tether follows original physics fragment")
 game._action("attack");await ticks(3)
 check(not tether.visible and not is_instance_valid(game.held_debris),"throw immediately hides tether")
 game._action("shield");await ticks(3)
 var shield:MeshInstance3D=game._shield_mesh
 check(is_instance_valid(shield) and shield.material_override is ShaderMaterial and game.player.shield_left>0.0,"actual ability instantiates shield lattice")
 var initial:float=shield.material_override.get_shader_parameter("charge")
 await ticks(40)
 check(float(shield.material_override.get_shader_parameter("charge"))<initial,"shield visible charge tracks real remaining time")
 game.player.shield_left=.03;await ticks(8)
 check(not is_instance_valid(game._shield_mesh),"expired shield mesh released")
 check(game.fx.magnetic_tether==tether,"one tether reused throughout")
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("PERSISTENT_VFX_GATE ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
