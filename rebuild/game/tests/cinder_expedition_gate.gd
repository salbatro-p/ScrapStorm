extends "res://tests/field_record_gate.gd"
## Actual ninth-sector expedition; real records on opposite banks, real
## anchor actions and reverse travel. Hostiles paused only for isolation.
func build_grid(_index:int)->void:
 grid=AStarGrid2D.new();grid.region=Rect2i(-62,-55,125,111);grid.cell_size=Vector2.ONE;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 var space:PhysicsDirectSpaceState3D=game.live.get_world_3d().direct_space_state
 var capsule:=CapsuleShape3D.new();capsule.radius=.50;capsule.height=1.75
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.collision_mask=1
 for z in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   var id:=Vector2i(x,z)
   var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,2,z),Vector3(x,-1,z),1))
   var good:bool=not hit.is_empty() and absf(hit.position.y)<.1 and hit.normal.y>.65
   if good:
    q.transform=Transform3D(Basis.IDENTITY,Vector3(x,hit.position.y+.94,z))
    good=space.intersect_shape(q,1).is_empty()
   if not good:grid.set_point_solid(id,true)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func reach(at:Vector3)->bool:
 var route:=grid.get_id_path(nearest(game.player.global_position),nearest(at))
 if route.is_empty():return false
 var step:=1
 for i in range(5000):
  var pos:Vector3=game.player.global_position
  if Vector2(pos.x-at.x,pos.z-at.z).length()<.65:game.player.touch_move=Vector2.ZERO;await ticks(3);return game.player.is_on_floor()
  while step<route.size() and Vector2(pos.x-route[step].x,pos.z-route[step].y).length()<.42:step+=1
  var goal:=Vector2(at.x,at.z) if step>=route.size() else Vector2(route[step])
  var d:=goal-Vector2(pos.x,pos.z);var local:Vector3=game.player.global_basis.inverse()*Vector3(d.x,0,d.y).limit_length(1)
  game.player.touch_move=Vector2(local.x,local.z);await physics_frame;meters+=game.player.global_position.distance_to(pos)
 game.player.touch_move=Vector2.ZERO;return false
func crossing(id:String,reverse:bool)->bool:
 var sys=game.world.inertia_system;var data:Dictionary=sys.bridges[id]
 var approach:=Vector3(0,.15,float(data.far)-3.0 if reverse else float(data.near)+3.0)
 build_grid(8)
 if not await reach(approach):return false
 var station_id:=id+"_north" if reverse else id
 for i in range(4):aim(sys.target_position(station_id));await ticks(2)
 for i in range(1200):
  if sys.held_id==id:break
  if sys.aligned(station_id) and game.player.energy>=14.1 and game.cooldowns.inertia<.05:
   aim(sys.target_position(station_id));game.hud.action.emit("inertia",null)
   if sys.held_id==id:break
  await physics_frame
 if sys.held_id!=id:return false
 var dest:=float(data.near)+1.2 if reverse else float(data.far)-1.2
 for i in range(1000):
  var p:Vector3=game.player.global_position
  if (reverse and p.z>=dest) or (not reverse and p.z<=dest):
   game.player.touch_move=Vector2.ZERO;await ticks(4);return game.player.is_on_floor()
  if p.y<-.4:return false
  var v:=Vector3(-p.x*.7,0,1 if reverse else -1).limit_length(1)
  var local:Vector3=game.player.global_basis.inverse()*v;game.player.touch_move=Vector2(local.x,local.z)
  await physics_frame;meters+=game.player.global_position.distance_to(p)
 game.player.touch_move=Vector2.ZERO;return false
func collect(marker:Node3D)->void:
 build_grid(8)
 var found:bool=await walk(marker)
 check(found and game._nearest_interaction()==marker,"ordinary native route to "+str(marker.get_meta("field_record_id",marker.get_meta("echo_id",""))))
 if found:
  game.hud.action.emit("interact",null);await ticks(3);check(marker.completed,"actual journal discovery");recovered+=1
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_CINDER_SAVE");var original:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.chapter==17 and c.expedition_sectors().size()==9,"earned Cinder checkpoint unlocks ninth sector")
 c.camera_mode="fpp";c.save_at();c.save_settings()
 var before:=c.snapshot()
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 game.hud.show_challenge();game.hud.action.emit("expeditions_menu",null);await ticks(3)
 check(game.hud._expedition_stats[8]=={"recovered":0,"total":3},"real ninth card shows correct undiscovered count")
 game.hud.action.emit("expedition_begin",8);await ticks(5)
 check(game.state=="cinematic" and game.hud._cinematic_title=="Cinder Gyre","actual ninth cinematic return")
 game.hud.action.emit("cinematic_skip",null);await ticks(6)
 check(game.state=="play" and game.campaign.mode=="expedition" and game._inertia_unlocked(),"real ninth sector free exploration")
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 var records:Array=game.bonus_markers.duplicate()
 var shift:Node3D;var reserve:Node3D;var echo:Node3D
 for marker in records:
  if marker.get_meta("field_record_id","")=="cinder_shift":shift=marker
  elif marker.get_meta("field_record_id","")=="cinder_reserve":reserve=marker
  elif marker.has_meta("echo_id"):echo=marker
 check(is_instance_valid(shift) and is_instance_valid(reserve) and is_instance_valid(echo),"three unique actual markers")
 await collect(shift)
 check(await crossing("intake",false),"real first Anchor crossing in Expedition")
 check(await crossing("return",false),"real second Anchor crossing in Expedition")
 await collect(reserve);await collect(echo)
 check(game.campaign.expedition_stat(8)=={"recovered":3,"total":3} and game.campaign.progress==0,"all three recovered with no story objective credit")
 check(await crossing("return",true),"actual far-bank Anchor safely returns across second gap")
 check(await crossing("intake",true),"actual far-bank Anchor safely returns across first gap")
 check(game.player.global_position.z>16 and game.player.is_on_floor(),"returned to initial dry platform")
 game.hud.action.emit("menu",null);await ticks(4)
 var disk:=Campaign.new();check(disk.load_at(),"independent Cinder story checkpoint")
 var expected:=before.duplicate(true);expected.field_records={"cinder_shift":true,"cinder_reserve":true};expected.echoes={"8:signal":true};expected.scrap+=25
 check(disk.snapshot()==expected,"only actual discoveries +25 merge; no duplicate/story changes")
 check(FileAccess.get_sha256(source)==original,"earned source bytes unchanged")
 game.queue_free();await process_frame;OS.delay_msec(500);await process_frame
 print("CINDER_EXPEDITION_GATE ",checks-fails,"/",checks," recovered=",recovered," walk_m=",meters)
 quit(1 if fails else 0)
