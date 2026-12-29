extends SceneTree
## Autonomous controller-level route. Uses pathfinding queries and actual normal
## movement/actions only; does not teleport, write HP, grant currency or skip a chapter.
## This is not an independent human/Android playtest.
const Main=preload("res://main.tscn")
const Design=preload("res://world/afterlight_design.gd")
const Orison=preload("res://world/orison_receivers.gd")
const OrisonFinal=preload("res://world/orison_final.gd")
const Foundry=preload("res://world/iteration_foundry_design.gd")
var game
var astar:AStarGrid2D
var touch_down:=false
var touch_origin:=Vector2(110,550)
var touch_last:=Vector2(110,550)
var steps:=0
var distance:=0.0
var previous:=Vector3.ZERO
var samples:=0
var last_sector:=-1
var elapsed_sim:=0.0
var failures:=[]
var chapter_records:=[]
var action_count:=0
var debug_durations:={}
var last_path:Array[Vector2i]=[]
var last_repath:=0
var last_goal:=Vector3(INF,0,INF)
var coverage_attempted:=false
var bridge_witness:=0
var prism_casts:=0
var ward_openings:=0
var inertia_casts:=0
var inertia_ward_openings:=0
var verified_crossings:=0
var foundry_duct:=-1
var foundry_stage:="approach"
var foundry_cell:=-1
var foundry_cell_stage:="approach"
var foundry_extract_stage:=0
var foundry_fold_commits:=0
var foundry_crossings:=0
var foundry_unlocks:=0

func archive_earned_checkpoint(label:String)->void:
 var folder:=OS.get_environment("SCRAPSTORM_EARNED_DIR")
 if folder.is_empty():return
 DirAccess.make_dir_recursive_absolute(folder)
 var source:=ProjectSettings.globalize_path("user://scrapstorm-rebuild-v1.json")
 var destination:=folder+"/"+label+".json"
 if FileAccess.file_exists(source) and DirAccess.copy_absolute(source,destination)==OK:
  print("EARNED_CHECKPOINT ",label," sha256=",FileAccess.get_sha256(destination))

func _initialize()->void:
 call_deferred("run")

func frame(n:int=1)->void:
 for i in range(n):
  await physics_frame
  if game and game.player and game.state=="play":
   var current:Vector3=game.player.global_position
   var delta:float=previous.distance_to(current)
   if delta<0.55:distance+=delta
   previous=current
   elapsed_sim+=1.0/60.0;steps+=1;samples+=1
   if game.campaign.chapter==13 and steps%60==0:
    var boss:Node3D=game.active_boss
    if is_instance_valid(boss):
     var cam:Vector3=game.player.camera.global_position
     var center:Vector3=target_center(boss)
     print("HARBOR_TRACE ",JSON.stringify({"step":steps,"pos":str(current),"camera":str(cam),"boss_pos":str(boss.global_position),"boss_hp":boss.health,"boss_state":boss.state,"boss_guarded":boss.guarded,"energy":game.player.energy,"hp":game.player.health,"actor_range":current.distance_to(boss.global_position),"camera_range":cam.distance_to(center),"los":game._target_visible(boss,cam,center),"coverage_attempted":coverage_attempted,"cover":game.world.forge_system.status("cover_a"),"cd":game.cooldowns,"input":str(game.player.touch_move),"yaw":game.player.yaw,"pitch":game.player.pitch}))
   if game.campaign.chapter==16 and (steps%12==0 or current.y<-.08):
    var sys=game.world.inertia_system
    var v:Vector3=game.player.velocity
    var move:Vector2=game.player.touch_move
    var nearest=nearest_enemy(12)
    var space:PhysicsDirectSpaceState3D=game.player.get_world_3d().direct_space_state
    var ray:=PhysicsRayQueryParameters3D.create(current+Vector3.UP*.5,current-Vector3.UP*.8,1,[game.player.get_rid()])
    var support:Dictionary=space.intersect_ray(ray)
    print("CINDER_ROUTE_TRACE ",JSON.stringify({"step":steps,"pos":[current.x,current.y,current.z],"velocity":[v.x,v.y,v.z],"hp":game.player.health,"input":[move.x,move.y],"owned_touch":game.move_touch,"floor":game.player.is_on_floor(),"support":str(support.get("collider",null)),"held":sys.held_id,"hold_left":sys.hold_left,"intake_x":sys.bridges.intake.body.global_position.x,"return_x":sys.bridges.return.body.global_position.x,"intake_crossed":sys.crossed("intake"),"return_crossed":sys.crossed("return"),"nearest":str(nearest.global_position) if nearest!=null else ""}))
func touch(pressed:bool,pos:Vector2)->void:
 var event:=InputEventScreenTouch.new();event.index=0;event.position=pos;event.pressed=pressed
 Input.parse_input_event(event)
func drive(v:Vector2)->void:
 if not touch_down:
  touch(true,touch_origin);touch_down=true;touch_last=touch_origin
 var pos:=touch_origin+v.limit_length(1)*74.0
 var event:=InputEventScreenDrag.new();event.index=0;event.position=pos;event.relative=pos-touch_last
 touch_last=pos;Input.parse_input_event(event)
func stop_drive()->void:
 if touch_down:touch(false,touch_last);touch_down=false;touch_last=touch_origin

func action(name:String,val:Variant=null)->void:
 action_count+=1
 game.hud.action.emit(name,val)

func grid()->void:
 var harbor:bool=game.campaign.chapter in [12,13]
 var meridian:bool=game.campaign.chapter in [14,15]
 var cinder:bool=game.campaign.chapter>=16
 var basin:bool=game.campaign.chapter in [10,11]
 astar=AStarGrid2D.new();astar.region=Rect2i(-62,-55,125,111) if cinder else (Rect2i(-59,-53,119,107) if meridian else (Rect2i(-55,-52,111,105) if harbor else (Rect2i(-53,-48,107,97) if basin else Rect2i(-38,-38,77,77))));astar.cell_size=Vector2.ONE;astar.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;astar.update()
 var shape:=CapsuleShape3D.new();shape.height=1.55;shape.radius=0.44
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.collision_mask=1;query.collide_with_bodies=true;query.collide_with_areas=false
 var space:PhysicsDirectSpaceState3D=game.live.get_world_3d().direct_space_state
 var blocked:=0
 for z in range(astar.region.position.y,astar.region.end.y):
  for x in range(astar.region.position.x,astar.region.end.x):
   var y:=0.0
   if harbor or basin or meridian or cinder:
    var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,18,z),Vector3(x,-5,z),1))
    if hit.is_empty() or absf(hit.position.y-(0.0 if meridian or cinder else (.15 if harbor else Design.height_at(Vector2(x,z)))))>.22 or hit.normal.y<.65:
     astar.set_point_solid(Vector2i(x,z),true);blocked+=1;continue
    y=hit.position.y
   query.transform=Transform3D(Basis.IDENTITY,Vector3(x,y+0.93,z))
   if not space.intersect_shape(query,1).is_empty():astar.set_point_solid(Vector2i(x,z),true);blocked+=1
 print("GRID blocked=",blocked)
 last_goal=Vector3(INF,0,INF);last_repath=0;last_path.clear()

func point(pos:Vector3)->Vector2i:
 return Vector2i(clampi(roundi(pos.x),astar.region.position.x,astar.region.end.x-1),clampi(roundi(pos.z),astar.region.position.y,astar.region.end.y-1))

func closest_free(id:Vector2i)->Vector2i:
 if not astar.is_point_solid(id):return id
 for radius in range(1,6):
  for x in range(-radius,radius+1):
   for y in range(-radius,radius+1):
    var p:=id+Vector2i(x,y)
    if astar.region.has_point(p) and not astar.is_point_solid(p):return p
 return id

func go_toward(target:Vector3)->void:
 var pos:Vector3=game.player.global_position
 if last_path.is_empty() or steps-last_repath>45 or last_goal.distance_to(target)>1.6:
  var a:=closest_free(point(pos));var b:=closest_free(point(target))
  last_path=astar.get_id_path(a,b,true)
  last_goal=target;last_repath=steps
 var next:=target
 while not last_path.is_empty():
  var p:Vector2i=last_path.front()
  next=Vector3(p.x,pos.y,p.y)
  if Vector2(next.x-pos.x,next.z-pos.z).length()>0.70:break
  last_path.pop_front()
 # QA path following: round-to-grid and full-speed drive can oscillate across
 # a diagonal cell boundary. In Meridian only, skip a preceding waypoint if
 # an actual capsule sweep proves the following short segment clear. This
 # changes only synthetic input, not player/AI position or level collision.
 if game.campaign.chapter==14 and last_path.size()>1:
  for k in range(mini(last_path.size()-1,3),0,-1):
   var q:Vector2i=last_path[k]
   var candidate:=Vector3(q.x,pos.y,q.y)
   var motion:=candidate-pos
   if motion.length_squared()<.25 or motion.length()>3.6:continue
   if not game.player.test_move(game.player.global_transform,motion,null,game.player.safe_margin):
    for _j in k:last_path.pop_front()
    next=candidate;break
 var v:=Vector3(next.x-pos.x,0,next.z-pos.z)
 if v.length()<0.22:drive(Vector2.ZERO);return
 var local:Vector3=game.player.global_basis.inverse()*v.normalized()
 drive(Vector2(local.x,local.z))

func drive_world(target:Vector3)->void:
 var pos:Vector3=game.player.global_position
 var d:=Vector3(target.x-pos.x,0,target.z-pos.z)
 if d.length()<.22:drive(Vector2.ZERO);return
 var input:Vector3=game.player.global_basis.inverse()*d.limit_length(1)
 drive(Vector2(input.x,input.z))

func cross_anchor()->void:
 var sys=game.world.inertia_system
 var id:="intake" if not sys.crossed("intake") else "return"
 var data:Dictionary=sys.bridges[id]
 var pos:Vector3=game.player.global_position
 if sys.held_id==id:
  drive_world(Vector3(0,0,float(data.far)-1.25))
  return
 var approach:=Vector3(0,.15,float(data.near)+3.0)
 if Vector2(pos.x-approach.x,pos.z-approach.z).length()>1.0:
  go_toward(approach);return
 stop_drive()
 aim(sys.target_position(id))
 if sys.aligned(id) and game.player.energy>16 and game.cooldowns.inertia<.05:
  var before:float=game.player.energy
  action("inertia")
  if game.player.energy<before-10:inertia_casts+=1

func aim(target:Vector3)->void:
 var o:Vector3=game.player.camera.global_position
 var d:Vector3=o.direction_to(target)
 var wanted_yaw:=atan2(-d.x,-d.z)
 var yaw_delta:=wrapf(wanted_yaw-game.player.yaw,-PI,PI)
 var wanted_pitch:=asin(clampf(d.y,-1,1))
 game.player.look(Vector2(-yaw_delta/0.003,-(wanted_pitch-game.player.pitch)/0.003))

func nearest_enemy(max_dist:float=INF)->Node3D:
 var best:Node3D=null;var min_dist:=max_dist
 for enemy in get_nodes_in_group("enemy"):
  if not is_instance_valid(enemy) or enemy.health<=0 or not game.live.is_ancestor_of(enemy):continue
  var d:float=game.player.global_position.distance_to(enemy.global_position)
  if d<min_dist:best=enemy;min_dist=d
 return best

func target_center(e:Node3D)->Vector3:
 var height:=1.0
 if e.has_method("get_meta"): # capsule origin is the base; boss has tall body
  for child in e.get_children():
   if child is CollisionShape3D and child.shape is CapsuleShape3D:
    height=child.position.y;break
 return e.global_position+Vector3.UP*maxf(0.48,height)

# QA-only locomotion planner: combat never treats a moving deck as safe
# retreat ground. Crossing still uses normal joystick + earned anchor.
# Predict real ground support along each candidate direction, including
# the stopping envelope from actual horizontal velocity. No runtime aid.
var combat_edge_rejections:=0
var combat_edge_alternatives:=0
func stable_support(at:Vector3)->bool:
 var space:PhysicsDirectSpaceState3D=game.player.get_world_3d().direct_space_state
 var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.45,at-Vector3.UP*.65,1,[game.player.get_rid()])
 var hit:=space.intersect_ray(q)
 if hit.is_empty() or hit.normal.y<.65 or absf(hit.position.y-at.y)>.35:return false
 return not str(hit.collider.name).begins_with("InertialDeck")

func supported_sweep(dir:Vector3, distance_:float)->bool:
 var origin:Vector3=game.player.global_position
 var sideways:=Vector3(-dir.z,0,dir.x)
 for n in range(1,ceili(distance_/.35)+1):
  var p:=origin+dir*minf(float(n)*.35,distance_)
  if not stable_support(p) or not stable_support(p+sideways*.27) or not stable_support(p-sideways*.27):return false
 return true

func safe_cinder_combat_input(desired:Vector2)->Vector2:
 if game.campaign.chapter!=16:return desired
 var v:Vector3=game.player.velocity;v.y=0
 # Brake before redirecting when momentum would already leave the deck.
 if v.length()>.15 and not supported_sweep(v.normalized(),maxf(.45,v.length()*v.length()/56.0+.30)):
  combat_edge_rejections+=1
  return Vector2.ZERO
 var baseline:Vector3=game.player.global_basis*Vector3(desired.x,0,desired.y)
 baseline.y=0;baseline=baseline.normalized()
 var alternatives:=[0.0,PI/4.0,-PI/4.0,PI/2.0,-PI/2.0,3.0*PI/4.0,-3.0*PI/4.0,PI]
 for angle:float in alternatives:
  var heading:=baseline.rotated(Vector3.UP,angle)
  if not supported_sweep(heading,2.15):
   combat_edge_rejections+=1
   continue
  if absf(angle)>.01:combat_edge_alternatives+=1
  var local:Vector3=game.player.global_basis.inverse()*heading
  return Vector2(local.x,local.z).normalized()
 return Vector2.ZERO

func fight(e:Node3D)->void:
 if not is_instance_valid(e):return
 var center:=target_center(e);var d:float=game.player.global_position.distance_to(e.global_position)
 aim(center)
 if d>11.0:
  go_toward(e.global_position)
 else:
  var dir:=Vector2(1 if (steps/90)%2==0 else -1,0.62 if d<6.5 else -0.12)
  var prospective:Vector3=game.player.global_position+game.player.global_basis*Vector3(dir.x,0,dir.y)*2.0
  if astar.is_point_solid(point(prospective)):dir.x=-dir.x
  if d<4.0 and not astar.is_point_solid(point(game.player.global_position+game.player.global_basis*Vector3(0,0,2.0))):dir.y=0.95
  drive(safe_cinder_combat_input(dir.normalized()))
 if e.kind=="witness" and d<13 and game.player.energy>45 and game.cooldowns.thread<.05:action("thread")
 if d<24 and game.player.energy>10 and game.cooldowns.arc<0.05:action("attack")
 if d<5.4 and game.player.energy>29 and game.cooldowns.pulse<0.05:action("pulse")
 if d<9 and game.player.energy>27 and game.cooldowns.shield<0.05:action("shield")
 if game.player.energy>35 and game.cooldowns.magnet<0.05 and d<10:action("magnet")

func near_goal(p:Vector3,distance_:float=.56)->bool:
 var at:Vector3=game.player.global_position
 return Vector2(p.x-at.x,p.z-at.z).length()<distance_
func change_fold(compact:bool)->void:
 stop_drive()
 var f=game.player.foldframe
 if f.compact()!=compact and not f.transitioning() and game.cooldowns.foldframe<.05 and (not compact or game.player.energy>=f.charge_cost):action("foldframe")
func foundry_duct_step()->void:
 if foundry_duct<0:
  if game.campaign.progress>=3:return
  foundry_duct=game.campaign.progress;foundry_stage="approach"
 var d:Dictionary=Foundry.DOCKS[foundry_duct];var x:float=d.x;var z:float=d.z
 var near:=Vector3(x,0,z+4.2);var far:=Vector3(x,0,z-4.2);var f=game.player.foldframe
 if foundry_stage=="approach":
  if not near_goal(near):drive_world(near)
  else:
   change_fold(true)
   if f.state=="compact":foundry_stage="cross"
 elif foundry_stage=="cross":
  if not near_goal(far):drive_world(far)
  else:
   stop_drive()
   if game.campaign.progress>foundry_duct:foundry_stage="stand"
 elif foundry_stage=="stand":
  change_fold(false)
  if f.state=="normal":foundry_duct=-1;foundry_stage="approach"
func foundry_cell_step()->void:
 if foundry_cell<0:
  for i in Foundry.CONSOLES.size():
   if not game.foundry_consoles.has(i):foundry_cell=i;break
  foundry_cell_stage="approach"
  if foundry_cell<0:return
 var cp:Vector3=Foundry.CONSOLES[foundry_cell];var near:=Vector3(cp.x,0,-44.2);var inside:=Vector3(cp.x,0,-49.9);var f=game.player.foldframe
 if foundry_cell_stage=="approach":
  if not near_goal(near):drive_world(near)
  else:
   change_fold(true)
   if f.state=="compact":foundry_cell_stage="inside"
 elif foundry_cell_stage=="inside":
  if not near_goal(inside):drive_world(inside)
  else:
   stop_drive();action("interact")
   if game.foundry_consoles.has(foundry_cell):foundry_unlocks+=1;foundry_cell_stage="leave"
 elif foundry_cell_stage=="leave":
  if not near_goal(near):drive_world(near)
  else:
   change_fold(false)
   if f.state=="normal":foundry_cell=-1;foundry_cell_stage="approach"
func foundry_heading_safe(d:Vector3)->bool:
 var p:Vector3=game.player.global_position;var goal:=p+d*2.2
 if absf(goal.x)>60 or absf(goal.z)>59:return false
 if game.campaign.chapter==19 and (absf(goal.x)>14 or goal.z>-41.7 or goal.z<-57.3):return false
 if game.campaign.chapter==21 and (absf(goal.x)>10.8 or goal.z>-2.0 or goal.z<-18.8):return false
 var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.75,goal+Vector3.UP*.75,1,[game.player.get_rid()])
 return game.player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func foundry_fight(e:Node3D)->void:
 if not is_instance_valid(e):return
 var to:Vector3=e.global_position-game.player.global_position;to.y=0
 var d:=to.length();var dir:=to.normalized()
 aim(target_center(e))
 var side:float=1.0 if (steps/90)%2==0 else -1.0
 var desired:Vector3=(dir.cross(Vector3.UP)*side+.55*dir*(1 if d>9 else -1)).normalized()
 if d>15:desired=dir
 if not foundry_heading_safe(desired):
  if foundry_heading_safe(-desired):desired=-desired
  elif foundry_heading_safe(dir):desired=dir
  else:desired=Vector3.ZERO
 var local:Vector3=game.player.global_basis.inverse()*desired
 drive(Vector2(local.x,local.z))
 if game.cooldowns.arc<.05 and game.player.energy>10:action("attack")
 if d<5.4 and game.cooldowns.pulse<.05 and game.player.energy>30:action("pulse")
 if e.state==2 and game.cooldowns.shield<.05 and game.player.energy>28:action("shield")
 if d<10 and game.cooldowns.magnet<.05 and game.player.energy>35:action("magnet")
func foundry_extraction()->void:
 if game.player.foldframe.compact() or game.player.foldframe.transitioning():change_fold(false);return
 var end:Vector3=game.exit_marker.global_position
 if foundry_extract_stage==0:
  var p:=Vector3(8,0,-46)
  if near_goal(p):foundry_extract_stage=1
  else:drive_world(p);return
 if foundry_extract_stage==1:
  var p:=end+Vector3(2,0,1.0)
  if near_goal(p):foundry_extract_stage=2
  else:drive_world(p);return
 stop_drive();action("interact")

func orison_walk(target:Vector3,limit:=540)->bool:
 for i in limit:
  if game.state!="play":stop_drive();return false
  if near_goal(target,.25):stop_drive();await frame(12);return true
  drive_world(target);await frame()
 stop_drive();await frame(12);return false
func orison_trace(start:Vector3,a:Vector3,b:Vector3,via:Array,door:CollisionShape3D)->bool:
 if not await orison_walk(start):return false
 action("counterpart");await frame(3)
 if game.counterpart.state!="recording":return false
 for point in via:
  if not await orison_walk(point):return false
 if not await orison_walk(a):return false
 for i in 380:
  if game.counterpart.state!="recording":break
  await frame()
 if game.counterpart.state!="ready":return false
 action("counterpart");await frame(3)
 if game.counterpart.state!="playing":return false
 if not await orison_walk(b):return false
 for i in 380:
  if door.disabled:break
  await frame()
 return door.disabled
func orison_route()->bool:
 for index in Orison.ROOMS.size():
  var r:Dictionary=Orison.ROOMS[index]
  var before:int=game.campaign.progress
  if not await orison_trace(r.start,r.a,r.b,r.via,game.world.orison_system.door_shapes[index]):return false
  if game.campaign.progress!=before:return false
  if not await orison_walk(Vector3(0,.015,float(r.z)-4.35)):return false
  if not await orison_walk(Vector3(0,.015,float(r.z)-7.0)):return false
  if game.campaign.progress!=before+1:return false
 return game.mission_complete
func orison_guardian_fight(e:Node3D)->void:
 if not is_instance_valid(e):return
 var to:Vector3=e.global_position-game.player.global_position;to.y=0
 var d:=to.length();var dir:=to.normalized()
 aim(e.global_position+Vector3.UP*1.72)
 var side:float=1.0 if (steps/90)%2==0 else -1.0
 var desired:Vector3=(dir.cross(Vector3.UP)*side+.55*dir*(1 if d>9 else -1)).normalized()
 if d>15:desired=dir
 if not foundry_heading_safe(desired):
  if foundry_heading_safe(-desired):desired=-desired
  elif foundry_heading_safe(dir):desired=dir
  else:desired=Vector3.ZERO
 var local:Vector3=game.player.global_basis.inverse()*desired
 drive(Vector2(local.x,local.z))
 var visible:bool=game._target_visible(e,game.player.camera.global_position,target_center(e))
 # The QA pilot budgets charge instead of wasting casts into real cover.
 # A visible warning's committed windup reserves enough for the real shield.
 var energy:float=game.player.energy
 if visible and e.state==2 and float(e._remaining)<.45 and game.cooldowns.shield<.05 and energy>=25.0:
  action("shield")
 elif visible and d<17.5 and game.cooldowns.arc<.05 and (energy>=31.0 or (e.health<65.0 and energy>=7.0)):
  action("attack")
 if visible and d<5.4 and game.cooldowns.pulse<.05 and game.player.energy>57.0:action("pulse")
 if steps%300<5:print("ORISON_TRACE ",steps," pos=",game.player.global_position," bosspos=",e.global_position," hp=",game.player.health," boss=",e.health," energy=",game.player.energy," guard=",e.guarded," los=",game._target_visible(e,game.player.camera.global_position,target_center(e)))
func orison_final_route()->bool:
 if not await orison_trace(OrisonFinal.START,OrisonFinal.CYAN,OrisonFinal.IVORY,[],game.world.orison_system.door_shapes[0]):return false
 if game.active_boss.guarded:return false
 return await orison_walk(Vector3(0,.015,1.2)) and await orison_walk(Vector3(0,.015,-4.5))
func run()->void:
 root.size=Vector2i(1280,720)
 var start_wall:=Time.get_ticks_msec()
 var perspective:="tpp" if "--tpp-route" in OS.get_cmdline_user_args() else "fpp"
 var hard:="--hard-route" in OS.get_cmdline_user_args()
 var alternate:="--alternate-choices" in OS.get_cmdline_user_args()
 var base_choice:="wait" if alternate else "awaken"
 var archive_choice:="preserve" if alternate else "transmit"
 var harbor_choice:="reserve" if alternate else "blueprints"
 var meridian_choice:="shelter" if alternate else "broadcast"
 var cinder_choice:="reserve_motion" if alternate else "cadence"
 var foundry_choice:="keep_templates" if alternate else "share_forms"
 var orison_choice:="quiet_interval" if alternate else "all_voices"
 game=Main.instantiate();root.add_child(game);await frame(6)
 if hard:action("settings");action("difficulty","hard");action("settings_back");await frame(4)
 action("new_game");await frame(6)
 if game.state=="cinematic":action("cinematic_skip");await frame(3)
 for chapter in range(22):
  if game.campaign.difficulty!=(2 if hard else 1):
   failures.append("difficulty not preserved");break
  if game.campaign.chapter!=chapter or game.state!="chapter":
   failures.append("chapter entry %d"%chapter);break
  action("chapter_begin");await frame(10)
  action("camera",perspective);await frame(36 if perspective=="tpp" else 4)
  previous=game.player.global_position
  var chapter_distance:=distance;var chapter_time:=elapsed_sim;var chapter_steps:=steps;var entry_scrap:int=game.campaign.scrap;var exit_health:=0.0;var exit_progress:=0
  if chapter<18:grid()
  elif chapter<20:
   foundry_duct=-1;foundry_cell=-1;foundry_extract_stage=0
   game.player.foldframe.transition_committed.connect(func(v:bool):
    if v:foundry_fold_commits+=1)
  if chapter==15:game.world.prism_system.ward_changed.connect(func(open:bool):
   if open:ward_openings+=1)
  if chapter==16:game.world.inertia_system.crossing_verified.connect(func(_id:String):verified_crossings+=1)
  if chapter==17:game.world.inertia_system.ward_changed.connect(func(open:bool):
   if open:inertia_ward_openings+=1)
  print("CHAPTER_START ",chapter+1," ",game.campaign.mission().title," hp=",game.player.health," scrap=",entry_scrap)
  var limit:=60*210
  while steps-chapter_steps<limit and game.state=="play" and game.campaign.chapter==chapter:
   if chapter==12 and game.world.forge_system!=null:
    var ready:=int(game.world.forge_system.is_ready("span_a"))+int(game.world.forge_system.is_ready("span_b"))
    if ready!=bridge_witness:bridge_witness=ready;grid()
   if chapter>=20:
    if chapter==20 and not game.mission_complete:
     if not await orison_route():failures.append("Orison three receiver route failed");break
    elif chapter==21 and is_instance_valid(game.active_boss) and game.active_boss.guarded:
     if not await orison_final_route():failures.append("Orison final paired ward failed");break
    elif game.mission_complete and is_instance_valid(game.exit_marker):
     var target:Vector3=game.exit_marker.global_position
     if chapter==21 and not await orison_walk(Vector3(0,.015,-15)):failures.append("Orison arena extraction path failed");break
     if not await orison_walk(target):failures.append("Orison extraction failed");break
     exit_health=game.player.health;exit_progress=game.campaign.progress;stop_drive();action("interact");await frame(5);break
    elif chapter==21 and is_instance_valid(game.active_boss):orison_guardian_fight(game.active_boss)
    await frame(5)
    continue
   if chapter>=18:
    if chapter==18:
     var f=game.player.foldframe
     var threat:=nearest_enemy(8.0)
     if foundry_duct>=0:foundry_duct_step()
     elif game.mission_complete and is_instance_valid(game.exit_marker):
      if near_goal(game.exit_marker.global_position,2.7):exit_health=game.player.health;exit_progress=game.campaign.progress
      foundry_extraction()
     elif threat and f.state=="normal":foundry_fight(threat)
     else:foundry_duct_step()
    else:
     if foundry_cell>=0 or (is_instance_valid(game.active_boss) and game.active_boss.guarded):foundry_cell_step()
     elif game.mission_complete and is_instance_valid(game.exit_marker):
      if near_goal(game.exit_marker.global_position,2.7):exit_health=game.player.health;exit_progress=game.campaign.progress
      foundry_extraction()
     elif is_instance_valid(game.active_boss):
      var x:float=game.player.global_position.x
      if absf(x)>13.0:drive_world(Vector3(signf(x)*10.0,0,-44.2))
      else:foundry_fight(game.active_boss)
    if steps%300<6:print("FOUNDRY_PROGRESS ",chapter+1," pos=",game.player.global_position," stance=",game.player.foldframe.state," progress=",game.campaign.progress," hp=",game.player.health," locks=",game.foundry_consoles.size())
    await frame(6)
    if game.campaign.chapter!=chapter or game.state!="play":break
    continue
   if game.mission_complete and is_instance_valid(game.exit_marker):
    var exit_distance:float=game.player.global_position.distance_to(game.exit_marker.global_position)
    if exit_distance<2.7:
     exit_health=game.player.health;exit_progress=game.campaign.progress;stop_drive();action("interact");await frame(5);break
    var nearby:=nearest_enemy(5.0)
    if nearby and game.player.health<55:
     fight(nearby)
    else:
     go_toward(game.exit_marker.global_position)
   else:
    var mission:Dictionary=game.campaign.mission()
    var task:String=mission.task
    var threat:=nearest_enemy(8.5)
    if threat and task!="boss" and not (task=="anchor" and game.world.inertia_system!=null and not game.world.inertia_system.held_id.is_empty()) and (chapter<10 or game._target_visible(threat,game.player.global_position+Vector3.UP,target_center(threat))):
     fight(threat)
    elif task=="demolish":
     var target:Node3D=null;var dmin:=INF
     for obj in get_nodes_in_group("destructible"):
      if not game.live.is_ancestor_of(obj) or not bool(obj.get_meta("mission_target",false)):continue
      var d:float=obj.global_position.distance_to(game.player.global_position)
      if d<dmin:target=obj;dmin=d
     if target:
      var p:Vector3=target.global_position+Vector3.UP*1.4
      if dmin>12.0:go_toward(target.global_position)
      else:
       drive(Vector2.ZERO);aim(p)
       if game.cooldowns.arc<0.05 and game.player.energy>9:action("attack")
     else:failures.append("no support targets");break
    elif task=="relay":
     var target:Node3D=null;var dmin:=INF
     for marker in game.mission_markers:
      if marker.completed:continue
      if bool(marker.get_meta("relay_locked",false)) and str(marker.get_meta("relay_mode"))=="sequence":continue
      var d:float=marker.global_position.distance_to(game.player.global_position)
      if d<dmin:target=marker;dmin=d
     if target:
      if dmin<2.5:
       stop_drive()
       if bool(target.get_meta("relay_locked",false)) and str(target.get_meta("relay_mode"))=="frozen":
        if game.cooldowns.pulse<0.05 and game.player.energy>25:action("pulse")
       elif bool(target.get_meta("relay_locked",false)) and str(target.get_meta("relay_mode"))=="resonance":
        var power:String=["pulse","magnet","shield"][int(target.get_meta("relay_index"))]
        if float(game.cooldowns[power])<.05 and game.player.energy>32:action(power)
       elif target.has_meta("thread_attuned") and not bool(target.get_meta("thread_attuned")):
        aim(game._thread_center(target))
        if game.cooldowns.thread<.05 and game.player.energy>20:action("thread")
       else:
        if game._nearest_interaction()==target:action("interact")
        else:
         var delta:Vector3=target.global_position-game.player.global_position;delta.y=0.
         var side:=Vector3(-delta.z,0,delta.x).normalized()
         var offset:Vector3=target.global_position+side*3.1
         if int((steps-chapter_steps)/180)%2==1:offset=target.global_position-side*3.1
         go_toward(offset)
      else:go_toward(target.global_position)
    elif task=="forge":
     var target:Node3D=null;var dmin:=INF
     for marker in game.mission_markers:
      if marker.completed:continue
      var d:float=marker.global_position.distance_to(game.player.global_position)
      if d<dmin:target=marker;dmin=d
     if target:
      if bool(target.get_meta("forge_survey",false)):
       if dmin<2.6:stop_drive();action("interact")
       else:go_toward(target.global_position)
      elif dmin<3.0:
       stop_drive();aim(target.global_position+Vector3.UP*1.26)
       if game.cooldowns.forge<.05 and game.player.energy>23:action("forge")
      else:go_toward(target.global_position)
    elif task=="anchor":cross_anchor()
    elif task=="prism":
     var node:Node3D=game._navigation_target()
     var prism=game.world.prism_system
     if is_instance_valid(node):
      var dist:float=node.global_position.distance_to(game.player.global_position)
      if prism.solved:
       if dist<2.6:stop_drive();action("interact")
       else:go_toward(node.global_position)
      elif dist<4.5 and game._target_visible(node,game.player.global_position+Vector3.UP*1.28,node.global_position):
       stop_drive();aim(node.global_position)
       if game.cooldowns.prism<.05 and game.player.energy>14 and prism.can_turn(str(node.get_meta("prism_id",""))):
        var before:float=game.player.energy
        action("prism")
        if game.player.energy<before-4:prism_casts+=1
      else:go_toward(node.global_position+Vector3(0,0,1.9))
    elif task=="boss":
     var boss:Node3D=game.active_boss
     if is_instance_valid(boss):
      if chapter==13 and not coverage_attempted and game.player.global_position.z<-23.0:
       var cover:Node3D=game.forge_markers.get("cover_a")
       if cover and game.player.global_position.distance_to(cover.global_position)<8.0 and game.player.global_position.distance_to(boss.global_position)>7.0:
        if game.player.global_position.distance_to(cover.global_position)<5.0:
         stop_drive();aim(cover.global_position+Vector3.UP*1.26)
         if game.cooldowns.forge<.05 and game.player.energy>25:action("forge");coverage_attempted=true
        else:go_toward(cover.global_position)
       else:coverage_attempted=true;fight(boss)
      elif chapter==15 and boss.guarded:
       var prism=game.world.prism_system
       var ward:Node3D=prism.station("ward")
       var dist:float=game.player.global_position.distance_to(ward.global_position)
       var dd:float=game.player.global_position.distance_to(boss.global_position)
       if prism.turns.has("ward"):fight(boss)
       elif dist<7.6 and game._target_visible(ward,game.player.global_position+Vector3.UP*1.28,ward.global_position):
        stop_drive();aim(ward.global_position)
        if game.cooldowns.prism<.05 and game.player.energy>14:
         var before:float=game.player.energy
         action("prism")
         if game.player.energy<before-4:prism_casts+=1
        if dd<9.0 and game.player.energy>28 and game.cooldowns.shield<.05:action("shield")
       else:
        go_toward(ward.global_position+Vector3(0,0,2.3))
        if dd<9.0 and game.player.energy>28 and game.cooldowns.shield<.05:action("shield")
      elif chapter==17 and boss.guarded:
       var sys=game.world.inertia_system
       var ward:Node3D=sys.stations["ward"]
       var target:Vector3=sys.target_position("ward")
       var dist:float=game.player.global_position.distance_to(ward.global_position)
       var dd:float=game.player.global_position.distance_to(boss.global_position)
       # A TPP actor may be inside the old 9.8m threshold while its
       # actual camera is still outside the real 12m ability range.
       # Approach the existing station, without granting the action.
       var camera_range:float=game.player.camera.global_position.distance_to(target)
       if dist<8.2 and camera_range<11.5 and game._target_visible(ward,game.player.global_position+Vector3.UP*1.28,target):
        stop_drive();aim(target)
        if sys.aligned("ward") and game.cooldowns.inertia<.05 and game.player.energy>16:
         var before:float=game.player.energy;action("inertia")
         if game.player.energy<before-10:inertia_casts+=1
        elif boss.attack_style=="piston" and boss.state==2:
         # The visible committed lane warns a lateral dodge. Use real input.
         var perpendicular:Vector3=boss._attack_direction.cross(Vector3.UP)
         var next:Vector3=game.player.global_position+perpendicular*1.9
         if astar.is_point_solid(point(next)):next=game.player.global_position-perpendicular*1.9
         drive_world(next)
        if dd<12 and game.player.energy>29 and game.cooldowns.shield<.05:action("shield")
       else:
        go_toward(ward.global_position+Vector3(-2.4,0,2.5))
        if dd<12 and game.player.energy>29 and game.cooldowns.shield<.05:action("shield")
      else:fight(boss)
    elif task=="kill":
     var e:=nearest_enemy()
     if e:fight(e)
    elif task=="survive":
     var e:=nearest_enemy(22)
     if e:fight(e)
     else:
      var pts:Array=game.sector_data.objective_positions
      go_toward(pts[int((steps-chapter_steps)/240)%pts.size()])
   if steps%300==0:
    print("PROGRESS ",chapter+1," time=", snappedf(elapsed_sim-chapter_time,.1)," pos=", game.player.global_position," progress=",game.campaign.progress," hp=",game.player.health," energy=",game.player.energy," enemies=",get_nodes_in_group("enemy").size())
   await frame(6)
  stop_drive()
  var detail={"chapter":chapter+1,"distance":distance-chapter_distance,"seconds":elapsed_sim-chapter_time,"health_at_exit":exit_health,"state":game.state,"progress_at_exit":exit_progress,"scrap_before":entry_scrap,"scrap_after":game.campaign.scrap}
  chapter_records.append(detail);print("CHAPTER_RESULT ",JSON.stringify(detail))
  if game.state=="downed" or (chapter not in [9,11,13,15,17,19,21] and game.campaign.chapter!=chapter+1):
   failures.append("chapter %d did not reach extraction: state %s"%[chapter+1,game.state]);break
  if chapter==9:
   if game.state=="ending" and game.end_pending:
    action("ending",base_choice);await frame(6)
    if game.state=="cinematic":action("cinematic_skip");await frame(4)
    if game.campaign.ending!=base_choice:failures.append("choice did not persist")
    if game.state=="ending_done":action("afterlight_begin");await frame(8)
    if game.state=="cinematic":action("cinematic_skip");await frame(4)
    if game.campaign.chapter!=10:failures.append("episode did not begin");break
   else:failures.append("final decision not reached");break
  if chapter==11:
   if game.state=="archive_ending":
    action("archive_decision",archive_choice);await frame(4)
    if game.campaign.afterlight_decision!=archive_choice or game.campaign.ending!=base_choice:failures.append("both decisions not persisted")
    if game.state=="ending_done":action("harbor_begin");await frame(8)
    if game.state=="cinematic":action("cinematic_skip");await frame(4)
    if game.campaign.chapter!=12:failures.append("harbor episode did not begin");break
   else:failures.append("archive decision not reached");break
  if chapter==13:
   if game.state=="harbor_ending":
    action("harbor_decision",harbor_choice);await frame(4)
    if game.campaign.harbor_decision!=harbor_choice or game.campaign.afterlight_decision!=archive_choice or game.campaign.ending!=base_choice:failures.append("three independent decisions not persisted")
    if game.state=="ending_done":action("meridian_begin");await frame(8)
    if game.state=="cinematic":action("cinematic_skip");await frame(4)
    if game.campaign.chapter!=14:failures.append("meridian episode did not begin");break
   else:failures.append("harbor decision not reached");break
  if chapter==15:
   if game.state=="meridian_ending":
    action("meridian_decision",meridian_choice);await frame(4);archive_earned_checkpoint("meridian")
    if game.campaign.meridian_decision!=meridian_choice or game.campaign.harbor_decision!=harbor_choice or game.campaign.afterlight_decision!=archive_choice or game.campaign.ending!=base_choice:failures.append("four decisions not preserved")
    var disk=preload("res://gameplay/campaign.gd").new()
    if not disk.load_at() or disk.meridian_decision!=meridian_choice or disk.chapter!=15:failures.append("independent final save readback failed")
   else:failures.append("meridian decision not reached")
   if prism_casts<6 or ward_openings<1:failures.append("insufficient real Prism usage")
   if game.state=="ending_done":action("cinder_begin");await frame(8)
   if game.state=="cinematic":action("cinematic_skip");await frame(4)
   if game.campaign.chapter!=16:failures.append("Cinder episode did not begin");break
  if chapter==17:
   if game.state=="cinder_ending":
    action("cinder_decision",cinder_choice);await frame(4);archive_earned_checkpoint("cinder")
    if game.campaign.cinder_decision!=cinder_choice or game.campaign.meridian_decision!=meridian_choice or game.campaign.harbor_decision!=harbor_choice or game.campaign.afterlight_decision!=archive_choice or game.campaign.ending!=base_choice:failures.append("five decisions not preserved")
    var disk=preload("res://gameplay/campaign.gd").new()
    if not disk.load_at() or disk.cinder_decision!=cinder_choice or disk.chapter!=17:failures.append("independent Cinder save readback failed")
   else:failures.append("Cinder decision not reached")
   if inertia_casts<3 or inertia_ward_openings<1 or verified_crossings!=2:failures.append("insufficient actual anchor and crossing witnesses")
   if game.state=="ending_done":action("foundry_begin");await frame(8)
   if game.state=="cinematic":action("cinematic_skip");await frame(4)
   if game.campaign.chapter!=18:failures.append("Foundry episode did not begin");break
  if chapter==18:
   foundry_crossings=exit_progress
   if foundry_fold_commits<3 or foundry_crossings!=3:failures.append("insufficient physical Foundry crossing witnesses")
  if chapter==19:
   if game.state=="foundry_ending":
    action("foundry_decision",foundry_choice);await frame(4);archive_earned_checkpoint("foundry")
    var disk=preload("res://gameplay/campaign.gd").new()
    if not disk.load_at() or disk.chapter!=19 or disk.foundry_decision!=foundry_choice or disk.cinder_decision!=cinder_choice or disk.meridian_decision!=meridian_choice or disk.harbor_decision!=harbor_choice or disk.afterlight_decision!=archive_choice or disk.ending!=base_choice:failures.append("six independent decisions did not persist")
   else:failures.append("Foundry decision not reached")
   if foundry_unlocks!=2 or foundry_fold_commits<5:failures.append("insufficient actual ward and compact witnesses")
   if game.state=="ending_done":action("orison_begin");await frame(8)
   if game.state=="cinematic":action("cinematic_skip");await frame(4)
   if game.campaign.chapter!=20:failures.append("Orison episode did not begin");break
   archive_earned_checkpoint("orison")
  if chapter==20:
   if exit_progress!=3:failures.append("three actual Orison crossings not witnessed")
  if chapter==21:
   if game.state=="orison_ending":
    action("orison_decision",orison_choice);await frame(4);archive_earned_checkpoint("completed")
    if game.state!="cinematic" or game.cinematic_kind!="orison_reply":failures.append("real reply cinematic not reached")
    else:
     action("cinematic_skip");await frame(4)
     if game.state!="ending_done":failures.append("reply skip did not reach ending review")
    var disk=preload("res://gameplay/campaign.gd").new()
    if not disk.load_at() or disk.chapter!=21 or disk.orison_decision!=orison_choice or disk.foundry_decision!=foundry_choice or disk.cinder_decision!=cinder_choice or disk.meridian_decision!=meridian_choice or disk.harbor_decision!=harbor_choice or disk.afterlight_decision!=archive_choice or disk.ending!=base_choice:failures.append("seven independent decisions did not persist")
   else:failures.append("Orison decision not reached")
   break
 var wall:=Time.get_ticks_msec()-start_wall
 var result={"perspective":perspective,"difficulty":"hard" if hard else "normal","decisions":[base_choice,archive_choice,harbor_choice,meridian_choice,cinder_choice,foundry_choice,orison_choice],"foundry_fold_commits":foundry_fold_commits,"foundry_crossings":foundry_crossings,"foundry_unlocks":foundry_unlocks,"inertia_casts":inertia_casts,"inertia_ward_openings":inertia_ward_openings,"verified_crossings":verified_crossings,"prism_casts":prism_casts,"ward_openings":ward_openings,"test":"autonomous controller route, actual movement/action input; no teleport, HP writes or debug grants","chapters":chapter_records,"failures":failures,"distance_m":distance,"simulation_seconds":elapsed_sim,"action_count":action_count,"physics_ticks":samples,"wall_ms":wall}
 print("CINDER_SAFE_PLANNER ",JSON.stringify({"candidate_rejections":combat_edge_rejections,"alternate_headings":combat_edge_alternatives}))
 print("PLAYTHROUGH_RESULT ",JSON.stringify(result))
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 quit(0 if failures.is_empty() and chapter_records.size()==22 else 1)
