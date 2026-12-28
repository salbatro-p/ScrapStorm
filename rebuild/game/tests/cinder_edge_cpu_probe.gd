extends SceneTree
const World=preload("res://world/world.gd")
const Player=preload("res://gameplay/player.gd")
const Enemy=preload("res://gameplay/enemy.gd")
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 var world=World.new();root.add_child(world);world.build_sector(8,false,false,false,true)
 var player=Player.new();root.add_child(player);player.global_position=Vector3(25,.15,17.5);player.active=true
 var foe=Enemy.new();foe.position=Vector3(25,.15,3.0);foe.configure("erased",player,1.0)
 var gaps:Array[Vector2]=[]
 for row:Dictionary in world.inertia_system.LAYOUT:gaps.append(Vector2(float(row.far_z),float(row.near_z)))
 foe.set_cinder_edge_policy(true,foe.position,gaps);root.add_child(foe);await ticks(24);foe.set_physics_process(false)
 await physics_frame
 if not foe.is_on_floor():push_error("CPU fixture foe not grounded");quit(1);return
 for variant in [false,true,true,false]:
  foe.set_cinder_edge_policy(variant,foe.global_position,gaps)
  var samples:Array[int]=[];var changed:=0
  for i in range(2000):
   var t:=Time.get_ticks_usec()
   var desired:=Vector3(0,0,4.0);var result:Vector3=foe._cinder_ground_motion(desired,12.0)
   samples.append(Time.get_ticks_usec()-t)
   if result!=desired:changed+=1
  if variant and changed==0:push_error("edge probe did not exercise actual unsupported ray");quit(1);return
  samples.sort()
  print("CINDER_EDGE_CPU ",JSON.stringify({"policy":variant,"calls":samples.size(),"p50_us":samples[1000],"p95_us":samples[1899],"p99_us":samples[1979],"max_us":samples.back(),"blocked_forward":changed}))
 foe.queue_free();player.queue_free();world.queue_free();await process_frame;OS.delay_msec(700);await process_frame
 quit()
