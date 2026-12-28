extends SceneTree
const World=preload("res://world/world.gd")
const Player=preload("res://gameplay/player.gd")
const Design=preload("res://world/iteration_foundry_design.gd")
var world;var actor;var checks:=0;var fails:Array[String]=[]
var distance:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l)
 if not ok:fails.append(l)
func ticks(n:int)->void:
 for i in n:await physics_frame
func walk(target:Vector3,limit:=1600)->bool:
 for i in range(limit):
  var previous:Vector3=actor.global_position
  var d:=Vector3(target.x-previous.x,0,target.z-previous.z)
  if d.length()<.35:
   actor.touch_move=Vector2.ZERO;await ticks(16);return true
  var local:Vector3=actor.global_basis.inverse()*d.limit_length(1)
  actor.touch_move=Vector2(local.x,local.z);await physics_frame
  distance+=previous.distance_to(actor.global_position)
 actor.touch_move=Vector2.ZERO;await ticks(16);return false
func run()->void:
 world=World.new();world.graphics_profile="performance";root.add_child(world);var data:Dictionary=world.build_sector(9)
 check(data.get("sector_name")=="Iteration Foundry" and world.build_report.foundry_low_ducts==3,"actual new sector")
 actor=Player.new();actor.foldframe_unlocked=true;actor.active=true;actor.position=data.spawn
 actor.set_meta("graphics_preset","performance");root.add_child(actor);await ticks(15)
 check(actor.is_on_floor(),"authored entry floor supports body")
 check(actor.fold_pose.modules.size()==6,"actual mobile exoskeleton modules imported")
 for row in Design.DOCKS:
  var x:float=row.x;var z:float=row.z
  check(await walk(Vector3(x,.15,z+4.2)),"ordinary walk to authored dock "+str(row.code))
  check(not await walk(Vector3(x,.15,z-3.0),120),"standing capsule cannot pass "+str(row.code))
  check(actor.global_position.z>z+1.5 and actor.is_on_floor(),"actual blocker contacts "+str(row.code))
  actor.foldframe.request();await ticks(24)
  check(actor.foldframe.state=="compact","fold at allowed bank "+str(row.code))
  check(await walk(Vector3(x,.15,z)),"real compact entry "+str(row.code))
  actor.foldframe.request();await ticks(24)
  check(actor.foldframe.state=="compact","cannot stand inside solid ceiling "+str(row.code))
  check(await walk(Vector3(x,.15,z-4.1)),"real compact exit "+str(row.code))
  actor.foldframe.request();await ticks(24)
  check(actor.foldframe.state=="normal" and actor.is_on_floor(),"restore stance and ground "+str(row.code))
 check(await walk(Vector3(-14,.15,-52)),"final archive court reachable")
 check(actor.global_position.z<-51 and actor.health==100,"no damage, teleport or skip")
 print("FOUNDRY_GEOMETRY_PROTOTYPE ",checks-fails.size(),"/",checks," walk=",distance," report=",JSON.stringify(world.build_report)," failures=",JSON.stringify(fails))
 actor.queue_free();world.queue_free();await process_frame;quit(1 if fails else 0)
