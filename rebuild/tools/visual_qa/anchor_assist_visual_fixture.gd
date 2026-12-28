extends Node
## Real Main scene and physical movement. Stage 2/3 hold the correctly
## armed phase for reproducible status screenshots; stage 4 re-enables
## simulation and actually latches/traverses. Hostiles paused for isolation.
const Main=preload("res://main.tscn")
var game
var busy:=false
func ticks(n:int)->void:
 for i in n:await get_tree().physics_frame
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func wait_state(value:String)->bool:
 for i in range(1200):
  if game.state==value:return true
  await get_tree().process_frame
 return false
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func walk(dest:float)->bool:
 for i in range(1500):
  var pos:Vector3=game.player.global_position
  if pos.z<=dest:game.player.touch_move=Vector2.ZERO;await ticks(3);return game.player.is_on_floor()
  if pos.y<-.4:game.player.touch_move=Vector2.ZERO;return false
  var v:Vector3=game.player.global_basis.inverse()*Vector3(-pos.x*.7,0,-1).limit_length(1)
  game.player.touch_move=Vector2(v.x,v.z);await get_tree().physics_frame
 return false
func actual_touch(action:String,value:Variant=null,exact:=false)->bool:
 for b in game.hud._buttons:
  if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:continue
  if str(b.get_meta("action_name",""))!=action:continue
  if exact and b.get_meta("action_value")!=value:continue
  var point:Vector2=b.get_global_transform_with_canvas()*(b.size*.5)
  if game.hud._button_at(point)!=b:return false
  for down in [true,false]:
   var e:=InputEventScreenTouch.new();e.index=2;e.pressed=down;e.position=point
   Input.parse_input_event(e);await get_tree().process_frame
  return true
 return false
func ensure_far(id:String)->bool:
 for i in range(900):
  var sys=game.world.inertia_system
  if absf(sin(float(sys.bridges[id].phase)))>.8:return true
  await get_tree().physics_frame
 return false
func dock_and_arm()->bool:
 var sys=game.world.inertia_system
 for i in range(4):aim(sys.target_position("intake"));await ticks(2)
 if not await ensure_far("intake"):return false
 aim(sys.target_position("intake"))
 if not await actual_touch("inertia"):return false
 return game.inertia_pending_id=="intake" and not sys.aligned("intake") and sys.held_id==""
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance","anchor_assist":false})
 game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);game.hud.action.emit("cinder_begin",null)
 if not await wait_state("cinematic"):push_error("Cinder not ready");return
 game.hud.action.emit("cinematic_skip",null);game.hud.action.emit("chapter_begin",null)
 if not await wait_state("play"):push_error("play not ready");return
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 game.hud.action.emit("pause",null);game.hud.action.emit("settings",null);game.hud._dispatch("settings_comfort",null)
 await select(0)
func select(id:int)->void:
 if busy:return
 busy=true
 var ok:=true
 match id:
  0:ok=game.hud.screen=="settings" and not game.campaign.anchor_assist
  1:ok=(await actual_touch("anchor_assist",true,true)) and game.campaign.anchor_assist
  2:
   game.hud.action.emit("settings_back",null);game.hud.action.emit("resume",null)
   ok=await walk(19.1)
   if ok:ok=await dock_and_arm()
   if ok:game.world.inertia_system.set_physics_process(false)
  3:
   ok=(await actual_touch("inertia")) and game.inertia_pending_id=="" and game.world.inertia_system.held_id==""
  4:
   game.world.inertia_system.set_physics_process(true)
   ok=await dock_and_arm()
   if ok:
    for i in range(450):
     if game.world.inertia_system.held_id=="intake":break
     await get_tree().physics_frame
    ok=game.world.inertia_system.held_id=="intake" and game.inertia_pending_id=="" and game.campaign.progress==0
   if ok:ok=(await walk(10.0)) and game.player.is_on_floor()
   if ok:aim(Vector3(0,1.8,4.0))
  5:
   game.hud.action.emit("pause",null);game.hud.action.emit("settings",null);game.hud.action.emit("language","ar");game.hud._dispatch("settings_comfort",null)
   ok=game.campaign.anchor_assist and game.campaign.language=="ar"
  6:
   game.hud.action.emit("settings_back",null);game.hud.action.emit("resume",null);game.hud.action.emit("camera","tpp");await ticks(32)
   ok=(await walk(2.7)) and game.campaign.progress==1 and game.world.inertia_system.crossed("intake")
 if not ok:push_error("Actual Anchor assist visual stage failed "+str(id));return
 await frames(6)
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"screen":game.hud.screen,"state":game.state,"pending":game.inertia_pending_id,"hold":game.inertia_pending_left,"assistance":game.campaign.anchor_assist,"camera":game.player.camera_mode,"progress":game.campaign.progress,"energy":game.player.energy,"ok":ok}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_6:select(e.physical_keycode-KEY_0)
