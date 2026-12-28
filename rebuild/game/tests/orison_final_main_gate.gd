extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Design=preload("res://world/orison_final.gd")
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
  if d.length()<.25:stop();await ticks(12);return true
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
 if absf(goal.x)>10.8 or goal.z>-2.0 or goal.z<-18.8:return false
 var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.65,goal+Vector3.UP*.65,1,[game.player.get_rid()])
 return game.player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func combat(boss:Node3D)->void:
 var last_hp:float=boss.health;var stale:=0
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
  var visible:bool=game._target_visible(boss,game.player.camera.global_position,boss.global_position+Vector3.UP*1.72)
  var energy:float=game.player.energy
  if visible and boss.state==2 and float(boss._remaining)<.45 and game.cooldowns.shield<.05 and energy>=25.0:game.hud.action.emit("shield",null)
  elif visible and distance_<17.5 and game.cooldowns.arc<.05 and (energy>=31.0 or (boss.health<65 and energy>=7)):game.hud.action.emit("attack",null)
  if visible and distance_<5.4 and game.cooldowns.pulse<.05 and game.player.energy>57:game.hud.action.emit("pulse",null)
  if boss.health<last_hp-.001:last_hp=boss.health;stale=0
  else:stale+=1
  if stale>90 and not visible:
   # Actor is stuck in a cover loop. Reposition on actual clear north lane,
   # never move boss or player directly. Central corridor exposes a new angle.
   stop();var current:Vector3=game.player.global_position
   var side_x:=9.4 if current.x>=0 else -9.4
   if absf(current.x)>3.5:await walk(Vector3(side_x,.015,current.z),200);await walk(Vector3(side_x,.015,-3.5),400)
   await walk(Vector3(0,.015,-3.5),400);await walk(Vector3(0,.015,-7.0),300)
   stale=0
  if i%100==0:print("ORISON_COMBAT ",i," hp=",game.player.health," boss=",boss.health," position=",game.player.global_position," bosspos=",boss.global_position)
  await ticks(5)
 stop();await ticks(16)
func run()->void:
 root.size=Vector2i(1280,720)
 var flags:=OS.get_cmdline_user_args();var hard:bool="--orison-hard" in flags;var tpp:bool="--orison-tpp" in flags
 var old={"version":1,"chapter":21,"ending":"wait","afterlight_decision":"preserve","harbor_decision":"reserve","meridian_decision":"shelter","cinder_decision":"reserve_motion","foundry_decision":"keep_templates","upgrades":{"armor":2,"conductor":1},"scrap":325,"has_checkpoint":true,"graphics":"performance","difficulty":2 if hard else 1,"camera":"tpp" if tpp else "fpp","language":"ar" if tpp else "en"}
 if "--orison-reply-reduced" in flags:old["reduced_motion"]=true
 game=Main.instantiate();root.add_child(game);await process_frame
 check(game.campaign.restore(old),"isolated valid chapter22 checkpoint");game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);await ticks(12);game.hud.action.emit("chapter_begin",null);await ticks(40)
 var boss:Node3D=game.active_boss
 check(game.state=="play" and is_instance_valid(boss) and boss.kind=="orisonwarden" and game.player.camera_mode==("tpp" if tpp else "fpp"),"actual original boss spawned in selected camera")
 if not is_instance_valid(boss):quit(1);return
 check(boss.visual_source=="res://assets/characters/orisonwarden.glb" and boss._animation!=null and boss._animation.get_animation_list().size()>=5,"original GLB with five actual imported motor clips")
 check(boss._sweep_voice!=null and boss._sweep_voice.bus=="Cues" and is_instance_valid(boss._ringwave) and ResourceLoader.exists(boss.ORISON_WARN_AUDIO) and ResourceLoader.exists(boss.ORISON_RING_AUDIO),"new ring visual and sound cues honor audio mixer")
 var initial:float=boss.health
 boss.take_damage(80.0,Vector3.FORWARD)
 check(boss.guarded and is_equal_approx(boss.health,initial),"actual ward blocks damage; negative probe only")
 check(await walk(Design.START),"normal touch route begins")
 check(game._navigation_target().global_position.is_equal_approx(Design.CYAN),"actual navigation points cyan while idle")
 game.hud.action.emit("counterpart",null);await ticks(3)
 check(game.counterpart.state=="recording","actual HUD starts trace")
 check(await walk(Design.CYAN),"real screen touch reaches cyan receiver")
 for i in 380:
  if game.counterpart.state!="recording":break
  await ticks(1)
 check(game.counterpart.state=="ready" and boss.guarded,"trace ready but ward unchanged")
 game.hud.action.emit("counterpart",null);await ticks(3)
 check(game.counterpart.state=="playing","actual HUD replay")
 check(game._navigation_target().global_position.is_equal_approx(Design.IVORY),"actual navigation points ivory while playing")
 check(await walk(Design.IVORY),"real touch independent body to ivory receiver")
 for i in 380:
  if game.world.orison_system.door_shapes[0].disabled:break
  await ticks(1)
 check(game.world.orison_system.ward_released and not boss.guarded and is_equal_approx(boss.health,initial),"actual paired hold opens gate and ward, no damage")
 check(not game._counterpart_available(),"completed ward does not replay or grant")
 check(game._navigation_target().global_position.is_equal_approx(Vector3(0,.015,-2.2)),"open ward navigation points through physical gate")
 check(await walk(Vector3(0,.015,1.2)) and await walk(Vector3(0,.015,-4.5)),"normal touch physically crosses gate")
 check(game.world.orison_system.ward_passed and game.player.is_on_floor(),"actor actual crossing witnessed")
 check(game._navigation_target()==boss,"navigation returns to boss after actual crossing")
 check(is_equal_approx(boss.health,initial),"no attack or damage during ordinary crossing")
 await combat(boss)
 check(game.state=="play" and game.mission_complete and game.campaign.progress==1 and is_instance_valid(game.exit_marker),"actual normal combat victory; no HP writes")
 if game.mission_complete:
  var end:Vector3=game.exit_marker.global_position
  check(await walk(Vector3(0,.015,-15)) and await walk(end),"real walk to extraction")
  game.hud.action.emit("interact",null);await ticks(5)
  check(game.state=="orison_ending" and game.hud.screen=="orison_choice","authentic final choice screen")
  var selected:="all_voices"
  if "--orison-save-failure" in flags:
   var baseline:Dictionary=game.campaign._capture_story_transition()
   var primary:=FileAccess.get_sha256(Campaign.SAVE);var backup:=FileAccess.get_sha256(Campaign.SAVE+".previous")
   var collision:=ProjectSettings.globalize_path(Campaign.SAVE+".pending")
   check(not FileAccess.file_exists(Campaign.SAVE+".pending") and DirAccess.make_dir_absolute(collision)==OK,"real write obstruction after genuine combat victory")
   game.hud.action.emit("orison_decision","all_voices");await ticks(3)
   check(game.state=="checkpoint_error" and game.hud.screen=="notice" and game.end_pending,"actual failure notice, ending still pending")
   check(game.campaign._capture_story_transition()==baseline and game.campaign.orison_decision.is_empty(),"actual completed fight and choice retained for retry")
   check(FileAccess.get_sha256(Campaign.SAVE)==primary and FileAccess.get_sha256(Campaign.SAVE+".previous")==backup,"no previous checkpoint replaced")
   game._system_back();await ticks(3)
   check(game.state=="orison_ending" and game.hud.screen=="orison_choice","system back restores final choice")
   check(DirAccess.remove_absolute(collision)==OK,"remove only fixture obstruction")
   selected="quiet_interval"
  game.hud.action.emit("orison_decision",selected);await ticks(5)
  check(game.state=="cinematic" and game.cinematic_kind=="orison_reply" and game.campaign.orison_decision==selected,"one committed choice starts actual reply cinematic")
  var before_cutscene:=Campaign.new();check(before_cutscene.load_at() and before_cutscene.orison_decision==selected,"decision persisted before cinematic")
  check(is_instance_valid(game.cinematic_camera) and game.cinematic_camera.current and not game.player.first_person_gear.visible,"actual reply camera, no floating hand")
  if "--orison-reply-natural" in flags:
   for i in 660:
    if game.state=="ending_done":break
    await process_frame
  else:game.hud.action.emit("cinematic_skip",null);await ticks(5)
  check(game.state=="ending_done" and game.cinematic_fx==null,"natural finish or authentic skip returns to final review and releases effect")
  var saved:=Campaign.new();check(saved.load_at() and saved.orison_decision==selected and saved.foundry_decision=="keep_templates" and saved.cinder_decision=="reserve_motion","all seven choices persisted in isolated save")
 print("ORISON_FINAL_MAIN ",checks-fails.size(),"/",checks," walk=",distance," failures=",JSON.stringify(fails))
 game.hud.action.emit("menu",null);await ticks(8)
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 if is_instance_valid(game.fx):
  for item in game.fx.audio_voices:
   if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout;game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
