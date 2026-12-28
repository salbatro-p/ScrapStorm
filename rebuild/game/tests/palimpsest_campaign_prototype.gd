extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Design=preload("res://world/iteration_foundry_design.gd")
var game;var checks:=0;var fails:Array[String]=[];var distance:=0.0
var pressed:=false;var origin:=Vector2(110,550);var last:=Vector2(110,550)
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l)
 if not ok:fails.append(l)
func ticks(n:int)->void:
 for i in n:await physics_frame
func touch(down:bool,at:Vector2)->void:
 var e:=InputEventScreenTouch.new();e.index=0;e.pressed=down;e.position=at;Input.parse_input_event(e)
func move(v:Vector2)->void:
 if not pressed:touch(true,origin);pressed=true;last=origin
 var pos:=origin+v.limit_length(1)*74.0
 var e:=InputEventScreenDrag.new();e.index=0;e.position=pos;e.relative=pos-last;Input.parse_input_event(e);last=pos
func stop()->void:
 if pressed:touch(false,last);pressed=false;last=origin
func walk(target:Vector3,limit:=1600)->bool:
 for i in range(limit):
  var before:Vector3=game.player.global_position
  var d:=Vector3(target.x-before.x,0,target.z-before.z)
  if d.length()<.45:stop();await ticks(18);return true
  var local:Vector3=game.player.global_basis.inverse()*d.limit_length(1)
  move(Vector2(local.x,local.z));await physics_frame;distance+=before.distance_to(game.player.global_position)
 stop();await ticks(18);return false
func aim(at:Vector3)->void:
 var cam:Vector3=game.player.camera.global_position
 var d:=cam.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1.0,1.0))-game.player.pitch)/.003))
func heading_safe(d:Vector3)->bool:
 var p:Vector3=game.player.global_position
 var goal:=p+d*2.2
 if absf(goal.x)>14.0 or goal.z>-41.7 or goal.z<-57.3:return false
 var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.65,goal+Vector3.UP*.65,1,[game.player.get_rid()])
 return game.player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func combat(boss:Node3D)->void:
 for i in range(2100):
  if game.state!="play" or not is_instance_valid(boss) or boss.health<=0:break
  var to:Vector3=boss.global_position-game.player.global_position;to.y=0
  var distance_:float=to.length();var direction:=to.normalized()
  aim(boss.global_position+Vector3.UP*1.72)
  var side:float=1.0 if (i/18)%2==0 else -1.0
  var desired:Vector3=(direction.cross(Vector3.UP)*side+.55*direction*(1 if distance_>9 else -1)).normalized()
  if distance_>15:desired=direction
  if not heading_safe(desired):
   if heading_safe(-desired):desired=-desired
   elif heading_safe(direction):desired=direction
   else:desired=Vector3.ZERO
  var local:Vector3=game.player.global_basis.inverse()*desired
  move(Vector2(local.x,local.z))
  if game.cooldowns.arc<.05 and game.player.energy>10:game.hud.action.emit("attack",null)
  if distance_<6 and game.cooldowns.pulse<.05 and game.player.energy>30:game.hud.action.emit("pulse",null)
  if boss.state==2 and game.cooldowns.shield<.05 and game.player.energy>28:game.hud.action.emit("shield",null)
  if i%100==0:print("PAL_COMBAT ",i," hp=",game.player.health," boss=",boss.health," position=",game.player.global_position," bosspos=",boss.global_position)
  await ticks(5)
 stop();await ticks(16)
func run()->void:
 root.size=Vector2i(1280,720)
 var old={"version":1,"chapter":19,"ending":"wait","afterlight_decision":"preserve","harbor_decision":"reserve","meridian_decision":"shelter","cinder_decision":"reserve_motion","upgrades":{"armor":2,"conductor":1},"scrap":325,"has_checkpoint":true,"graphics":"performance"}
 game=Main.instantiate();root.add_child(game);await process_frame
 check(game.campaign.restore(old),"isolated real Chapter20 checkpoint valid");game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);await ticks(8);game.hud.action.emit("chapter_begin",null);await ticks(40)
 var boss:Node3D=game.active_boss
 check(game.state=="play" and is_instance_valid(boss) and boss.kind=="palimpsest","actual new boss")
 check(boss.visual_source=="res://assets/characters/mobile/palimpsest.glb" and boss._animation!=null and boss._animation.get_animation_list().size()>=5,"authored rig + mobile asset in actual world")
 check(boss._sweep_voice!=null and boss._sweep_voice.bus=="Cues","boss signature honors audio mixer")
 # Feature fixture isolates unlocking from combat threat. Direct damage only
 # witnesses guard behavior, never defeats or grants progress.
 boss.set_physics_process(false)
 var initial:float=boss.health;boss.take_damage(80.0,Vector3.FORWARD)
 check(boss.guarded and is_equal_approx(boss.health,initial),"visible ward blocks damage before both service locks")
 for i in range(Design.CONSOLES.size()):
  var cp:Vector3=Design.CONSOLES[i];var before:int=game.foundry_consoles.size()
  check(await walk(Vector3(cp.x,.15,-44.2)),"ordinary input reaches service cell "+str(i))
  game.hud.action.emit("interact",null);await ticks(3)
  check(game.foundry_consoles.size()==before,"outside cannot activate console "+str(i))
  check(not await walk(Vector3(cp.x,.15,-49.8),90),"standing capsule physically blocked at cell "+str(i))
  game.hud.action.emit("foldframe",null);await ticks(46)
  check(game.player.foldframe.state=="compact","fold actual service access "+str(i))
  check(await walk(Vector3(cp.x,.15,-49.9)),"actual compact movement into service cell "+str(i))
  game.hud.action.emit("interact",null);await ticks(8)
  check(game.foundry_consoles.size()==before+1,"actual physical console verified "+str(i))
  game.hud.action.emit("interact",null);await ticks(3)
  check(game.foundry_consoles.size()==before+1,"no duplicate console "+str(i))
  check(boss.guarded==(i==0),"ward changes only after both cells "+str(i))
  check(await walk(Vector3(cp.x,.15,-44.2)),"compact exit "+str(i))
  game.hud.action.emit("foldframe",null);await ticks(44)
  check(game.player.foldframe.state=="normal" and game.player.is_on_floor(),"actual safe normal stance "+str(i))
 check(not boss.guarded and is_equal_approx(boss.health,initial),"unlocked ward, real HP intact")
 # Re-enable actual combat before any damage. Normal actions only thereafter.
 boss.set_physics_process(true)
 check(await walk(Vector3(10,.15,-44.5)),"ordinary move to combat court")
 await combat(boss)
 check(game.state=="play" and game.mission_complete and game.campaign.progress==1 and is_instance_valid(game.exit_marker),"actual boss combat victory, no HP writes")
 if game.mission_complete and is_instance_valid(game.exit_marker):
  var end:Vector3=game.exit_marker.global_position
  # Avoid template archive pedestal.
  await walk(Vector3(7,.15,-47.0));check(await walk(end+Vector3(2,0,1.0)),"real extraction walk")
  game.hud.action.emit("interact",null);await ticks(5)
  check(game.state=="foundry_ending" and game.hud.screen=="foundry_choice","actual new decision")
  var scrap:int=game.campaign.scrap
  game.hud.action.emit("foundry_decision","share_forms");await ticks(5)
  check(game.state=="ending_done" and game.campaign.foundry_decision=="share_forms" and game.campaign.scrap==scrap+35,"actual choice reward once")
  var saved:=Campaign.new();check(saved.load_at() and saved.foundry_decision=="share_forms" and saved.cinder_decision=="reserve_motion","all choices persisted by actual save")
 print("PALIMPSEST_CAMPAIGN_PROTOTYPE ",checks-fails.size(),"/",checks," walk=",distance," failures=",JSON.stringify(fails))
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 for item in game.fx.audio_voices:
  if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout
 game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
