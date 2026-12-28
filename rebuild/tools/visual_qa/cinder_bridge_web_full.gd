extends Node
## Real Main lifecycle, geometry isolation (hostiles paused), four normal
## movement crossings, real HUD Anchor and actual physics-server readback.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var trace:Array=[]
func ticks(n:int)->void:
 for i in n:await get_tree().physics_frame
func wait_state(value:String)->bool:
 for i in range(1200):
  if game.state==value:return true
  await get_tree().process_frame
 return false
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func walk(dest:float)->bool:
 var direction:float=signf(dest-game.player.global_position.z)
 for i in range(1800):
  var p:Vector3=game.player.global_position
  if (p.z-dest)*direction>=0:
   game.player.touch_move=Vector2.ZERO;await ticks(4);return game.player.is_on_floor()
  if p.y<-.4:
   game.player.touch_move=Vector2.ZERO
   print("FALL ",p)
   return false
  var d:Vector3=game.player.global_basis.inverse()*Vector3(-p.x*.7,0,direction).limit_length(1)
  game.player.touch_move=Vector2(d.x,d.z);await get_tree().physics_frame
 game.player.touch_move=Vector2.ZERO;return false
func crossing(id:String,reverse:bool)->bool:
 var sys=game.world.inertia_system
 var data:Dictionary=sys.bridges[id]
 var station_id:=id+"_north" if reverse else id
 var dock:float=float(data.far)-3.0 if reverse else float(data.near)+3.0
 if not await walk(dock):return false
 for i in range(4):aim(sys.target_position(station_id));await ticks(2)
 for i in range(1200):
  if sys.held_id==id:break
  if sys.aligned(station_id) and game.player.energy>=14.1 and game.cooldowns.inertia<.05:
   aim(sys.target_position(station_id));game.hud.action.emit("inertia",null)
   if sys.held_id==id:break
  await get_tree().physics_frame
 if sys.held_id!=id:return false
 await ticks(3)
 var body:AnimatableBody3D=data.body
 var server:Transform3D=PhysicsServer3D.body_get_state(body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM)
 var middle:float=(float(data.near)+float(data.far))*.5
 var ray:=PhysicsRayQueryParameters3D.create(Vector3(0,2,middle),Vector3(0,-2,middle),1,[game.player.get_rid()])
 var hit:Dictionary=game.live.get_world_3d().direct_space_state.intersect_ray(ray)
 var support:bool=not hit.is_empty() and hit.collider==body and absf(server.origin.z-middle)<.001 and absf(server.origin.y+.18)<.001
 var start:Vector3=game.player.global_position
 var hold:float=sys.hold_left
 game.hud.action.emit("pause",null);await ticks(15)
 var paused:bool=absf(sys.hold_left-hold)<.04
 game.hud.action.emit("resume",null);await ticks(3)
 var dest:float=float(data.near)+1.2 if reverse else float(data.far)-1.2
 var walked:bool=await walk(dest)
 var row:Dictionary={"id":id,"reverse":reverse,"support":support,"pause":paused,"walked":walked,"node":str(body.global_position),"server_at_anchor":str(server.origin),"from":str(start),"to":str(game.player.global_position),"crossed":sys.crossed(id)}
 trace.append(row);print("FULL_BRIDGE ",JSON.stringify(row))
 return support and paused and walked and (reverse or sys.crossed(id))
func run(id:int,mode:String)->void:
 trace.clear()
 game.campaign.restore({"version":1,"chapter":17,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance","camera":mode})
 game.campaign.save_at();game.campaign.save_settings()
 game.hud.show_challenge();game.hud.action.emit("expeditions_menu",null);await ticks(3)
 game.hud.action.emit("expedition_begin",8)
 if not await wait_state("cinematic"):push_error("Missing expedition cinematic");return
 game.hud.action.emit("cinematic_skip",null)
 if not await wait_state("play"):push_error("Missing expedition play");return
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 await ticks(8)
 if game.player.camera_mode!=mode:game.hud.action.emit("camera",mode);await ticks(34)
 var before:Dictionary=game.campaign.snapshot()
 var a:bool=await crossing("intake",false)
 var b:bool=await crossing("return",false) if a else false
 var c:bool=await crossing("return",true) if b else false
 var d:bool=await crossing("intake",true) if c else false
 var ended:Vector3=game.player.global_position
 var actual_mode:String=game.player.camera_mode
 var no_progress:bool=game.campaign.progress==0
 game.hud.action.emit("menu",null);await ticks(4)
 var disk:=Campaign.new();var loaded:bool=disk.load_at()
 var same_story:bool=loaded and before.chapter==disk.chapter and before.ending==disk.ending and before.meridian_decision==disk.meridian_decision
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"mode":actual_mode,"requested_mode":mode,"ok":a and b and c and d and same_story and no_progress and actual_mode==mode,"legs":[a,b,c,d],"trace":trace,"end":str(ended),"story_preserved":same_story,"expedition_no_story_credit":no_progress}))
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 await run(0,"fpp")
 await run(1,"tpp")
