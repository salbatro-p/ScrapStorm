extends SceneTree
const World=preload("res://world/world.gd")
const Player=preload("res://gameplay/player.gd")
var checks:=0
var failures:=0
var world
var player
var meters:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func ray_floor(x:float,z:float)->Dictionary:
 return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,4,z),Vector3(x,-2,z),1))
func walk(z:float)->bool:
 player.touch_move=Vector2(0,-1)
 for i in range(1300):
  var p:Vector3=player.global_position
  if p.z<=z:
   player.touch_move=Vector2.ZERO;await ticks(3);return true
  if p.y<-.40:player.touch_move=Vector2.ZERO;return false
  await physics_frame
  meters+=player.global_position.distance_to(p)
 player.touch_move=Vector2.ZERO;return false
func align(id:String)->bool:
 for i in range(1100):
  if world.inertia_system.aligned(id):return true
  await physics_frame
 return false
func run()->void:
 root.size=Vector2i(1280,720);world=World.new();world.graphics_profile="performance";root.add_child(world)
 var data:Dictionary=world.build_sector(8);await ticks(5)
 check(data.sector_name=="Cinder Gyre" and data.bounds.size==Vector2(132,116),"actual ninth sector with physical bounds")
 check(data.build_report.cinder_deck_1==1 and data.build_report.cinder_deck_2==1 and data.build_report.cinder_deck_3==1 and data.build_report.cinder_trenches==2,"three dry decks and two actual gaps")
 check(data.build_report.dynamic_bridge_bodies==2 and data.build_report.anchor_stations==4,"two dynamic deck systems and four bank stations")
 check(ray_floor(0,36).get("collider")==world._static and ray_floor(0,-5).get("collider")==world._static and ray_floor(0,-40).get("collider")==world._static,"actual solid floor on all three decks")
 var sys=world.inertia_system
 # Force no artificial fixture pose: initial authored phases leave central gaps clear.
 check(not sys.aligned("intake") and not sys.aligned("return") and ray_floor(0,10).is_empty() and ray_floor(0,-22).is_empty(),"no invisible fixed floor across actual trenches")
 var body:AnimatableBody3D=sys.bridges.intake.body
 check(body.get_child_count()>=7,"bridge has actual deck, railing shapes and visible details")
 check(ray_floor(body.global_position.x,10).get("collider")==body,"actual moving collider exists at visible bridge pose")
 player=Player.new();root.add_child(player);player.global_position=data.spawn;player.active=true;sys.set_observer(player);await ticks(8)
 check(player.is_on_floor(),"landed at authored spawn")
 check(await walk(18.9),"actual physical route from spawn to alignment station")
 check(await align("intake") and sys.try_anchor("intake"),"first true aligned lock")
 check(ray_floor(0,10).get("collider")==body,"aligned visible deck supports central ray")
 check(await walk(2.8) and player.is_on_floor() and sys.crossed("intake"),"actual physical crossing of first trench")
 check(await walk(-12) and player.is_on_floor(),"middle court path")
 check(await align("return") and sys.try_anchor("return"),"second real lock")
 check(await walk(-31.1) and player.is_on_floor() and sys.crossed("return"),"actual crossing second trench")
 check(await walk(-46.0) and player.is_on_floor(),"actual furnace approach")
 check(player.health==player.max_health,"safe physical passage without damage")
 var current:Vector3=sys.bridges.return.body.global_position
 for profile in ["balanced","quality","performance"]:
  world.set_graphics_profile(profile);await ticks(2)
  check(world.inertia_system==sys and sys.bridges.return.body!=null and sys.crossed("intake") and sys.crossed("return"),profile+" keeps same dynamic bodies/state")
  check(world._static.get_child_count()>20,profile+" collision present")
 world.build_sector(7,false,false,true);await ticks(4)
 check(world.inertia_system==null and is_instance_valid(world.prism_system),"sector change clears inertia system without affecting Prism")
 print("CINDER_WORLD_GATE ",checks-failures,"/",checks," walk_m=",meters," report=",JSON.stringify(data.build_report))
 quit(1 if failures else 0)
