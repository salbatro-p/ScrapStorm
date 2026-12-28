extends SceneTree
const Player=preload("res://gameplay/player.gd")
const Power=preload("res://gameplay/counterpart.gd")
const Ghost=preload("res://gameplay/counterpart_visual.gd")
const Receiver=preload("res://world/orison_receivers.gd")
var actor:CharacterBody3D;var ghost:Node3D;var power:RefCounted;var station:Node3D;var scene:Node3D
var checks:=0;var fails:Array[String]=[];var walked:=0.0;var unlocks:Array[int]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l);if not ok:fails.append(l)
func step(eligible:=true)->void:
 var before:Vector3=actor.position
 await physics_frame
 walked+=before.distance_to(actor.position)
 power.tick(1.0/60.0,eligible)
 station.tick(1.0/60.0,eligible,actor,power)
func ticks(n:int,eligible:=true)->void:
 for i in n:await step(eligible)
func walk(at:Vector3,limit:=480)->bool:
 for i in limit:
  var d:=Vector3(at.x-actor.position.x,0,at.z-actor.position.z)
  if d.length()<.22:actor.touch_move=Vector2.ZERO;await ticks(12);return true
  var l:=actor.global_basis.inverse()*d.limit_length(1);actor.touch_move=Vector2(l.x,l.z);await step()
 actor.touch_move=Vector2.ZERO;await ticks(12);return false
func route(points:Array)->bool:
 for point in points:
  if not await walk(point):return false
 return true
func run()->void:
 scene=Node3D.new();root.add_child(scene)
 station=Receiver.new();scene.add_child(station);station.completed.connect(func(i:int):unlocks.append(i))
 actor=Player.new();actor.position=Receiver.ROOMS[0].start;actor.active=true;actor.energy_recovery=0.0;scene.add_child(actor)
 ghost=Ghost.new();scene.add_child(ghost);power=Power.new();power.bind(actor,ghost,station.active_region());await ticks(20)
 check(actor.is_on_floor(),"actual solid station floor")
 check(station.batched_count>80 and station.static_batches.size()<station.batched_count,"room-partitioned static boxes batched")
 var preserved:=true
 for door in station.door_visuals:
  for mesh in door.find_children("*","MeshInstance3D",true,false):
   if not mesh.visible:preserved=false
 check(preserved,"moving door meshes stay independent")
 check(station.lamps.all(func(m):return m.visible),"state indicator meshes remain independent")
 for i in Receiver.ROOMS.size():
  var r:Dictionary=Receiver.ROOMS[i];var z:float=r.z;var start:Vector3=r.start;var a:Vector3=r.a;var b:Vector3=r.b
  power.reset();power.bind(actor,ghost,station.active_region())
  # Test real locked barrier as body, both main gate and wall wing.
  check(await route([Vector3(4.5,.015,start.z),Vector3(4.5,.015,z-4.35),Vector3(0,.015,z-4.35)]),"approach sealed gate %d"%i)
  check(not await walk(Vector3(0,.015,z-6.7),120) and actor.position.z>z-5.5,"actual closed door prevents passage %d"%i)
  check(await walk(Vector3(5.0,.015,z-4.3)),"approach wall wing %d"%i)
  check(not await walk(Vector3(5,.015,z-6.7),120) and actor.position.z>z-5.5,"actual wing prevents bypass %d"%i)
  # Room III central plinth extends north of A/B. Return around the east.
  check(await route([Vector3(4.8,.015,start.z),start]),"return on foot to start %d"%i)
  power.request();await ticks(2)
  check(power.state=="recording","start actual recording %d"%i)
  var path:Array=r.via.duplicate();path.append(a)
  check(await route(path),"record real room route %d"%i)
  # Keep actual path recorded until six seconds: independently walking to B
  # remains possible from the recording endpoint, even around plinths.
  for t in 380:
   if power.state!="recording":break
   await step()
  check(power.state=="ready" and power.points.size()<=121,"bounded room trace %d"%i)
  check(not station.opened[i],"single living player cannot open paired gate %d"%i)
  var cost_before:float=actor.energy;power.request();await ticks(2)
  check(power.state=="playing" and absf(actor.energy-(cost_before-18))<.01,"one replay charge %d"%i)
  check(await route([b]),"independent walk toward second receiver %d"%i)
  for t in 380:
   if station.opened[i]:break
   await step()
  check(station.opened[i],"paired presence releases seal %d"%i)
  check(station.indicator_levels[i]==6 and station.receiver_states[i]==Vector2i.ONE,"actual charge hold and both receiver lamps confirmed %d"%i)
  check(station.indicators[i].all(func(m):return m.visible and m.material_override==station.materials.signal),"six independent live status segments %d"%i)
  for t in 150:
   if station.door_shapes[i].disabled:break
   await step()
  check(station.door_shapes[i].disabled and station.door_visuals[i].position.y>=4.45,"door fully lifted before collider removal %d"%i)
  check(await route([Vector3(0,.015,z-4.35),Vector3(0,.015,z-7.0)]),"actual player crosses released gate %d"%i)
  check(actor.is_on_floor(),"crossing remains supported %d"%i)
  if not station.opened[i]:break
 check(unlocks==[0,1,2] and station.completed_count==3,"each gate completion exactly once and ordered")
 check(actor.health==actor.max_health and absf(actor.energy-46.0)<.02,"no free charge, HP or reward writes")
 print("ORISON_RECEIVER_GATE ",checks-fails.size(),"/",checks," walked=",walked," unlocks=",unlocks," failures=",JSON.stringify(fails))
 scene.queue_free();await process_frame;quit(1 if fails else 0)
