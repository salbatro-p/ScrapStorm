extends Node
## Actual engine render fixture, not a complete gameplay route. The first
## bridge sequence uses real input and actual action; boss chapter pose is
## an independent checkpoint fixture for close visual review.
const Main=preload("res://main.tscn")
var game
var busy:=false
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func ticks(n:int)->void:
 for i in n:await get_tree().physics_frame
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func walk(z:float)->bool:
 for i in range(2000):
  var p:Vector3=game.player.global_position
  if p.z<=z:game.player.touch_move=Vector2.ZERO;await ticks(3);return true
  if p.y<-.4:
   var sys=game.world.inertia_system
   print("CINDER_VISUAL_FALL ",JSON.stringify({"position":str(p),"held":sys.held_id,"hold_left":sys.hold_left,"bridge_x":sys.bridges.intake.body.global_position.x,"camera":game.player.camera_mode}))
   game.player.touch_move=Vector2.ZERO;return false
  var d:Vector3=game.player.global_basis.inverse()*Vector3(-p.x*.5,0,-1).limit_length(1)
  game.player.touch_move=Vector2(d.x,d.z);await get_tree().physics_frame
 game.player.touch_move=Vector2.ZERO;return false
func wait_state(value:String)->bool:
 for i in range(1200):
  if game.state==value:return true
  await get_tree().process_frame
 return false
func align(id:String)->bool:
 for i in range(1200):
  if game.world.inertia_system.aligned(id):return true
  await get_tree().physics_frame
 return false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);game.hud.action.emit("cinder_begin",null)
 await select(0)
func select(id:int)->void:
 if busy:return
 busy=true
 match id:
  0:
   if not await wait_state("cinematic"):push_error("No Cinder cinematic");return
   game.set_process(false);game.cinematic_elapsed=game.cinematic_duration*.35;game._tick_cinematic(0)
  1:
   game.set_process(true);game.hud.action.emit("cinematic_skip",null);game.hud.action.emit("chapter_begin",null)
   if not await wait_state("play"):push_error("No Cinder play");return
   for e in get_tree().get_nodes_in_group("enemy"):
    if game.live.is_ancestor_of(e):e.set_physics_process(false)
   if not await walk(19.1):push_error("Cinder actual docking failed");return
   aim(game.world.inertia_system.target_position("intake"))
  2:
   if not await align("intake"):push_error("No alignment");return
   aim(game.world.inertia_system.target_position("intake"));game.hud.action.emit("inertia",null)
   if game.world.inertia_system.held_id!="intake":push_error("Real Anchor not accepted");return
   aim(Vector3(0,1.8,4))
  3:
   game.hud.action.emit("camera","tpp");await ticks(32)
   var sys=game.world.inertia_system
   if sys.held_id!="intake":
    for i in range(4):aim(sys.target_position("intake"));await ticks(2)
    if not await align("intake"):push_error("No real renewed alignment");return
    game.hud.action.emit("inertia",null)
   if sys.held_id!="intake":push_error("Bridge not actually held before movement");return
   if not await walk(10.0):push_error("Actual bridge boarding failed");return
   game.world.inertia_system.set_physics_process(false);aim(Vector3(0,1.9,3))
  4:
   game.campaign.restore({"version":1,"chapter":17,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance","camera":"fpp"})
   game._start_chapter()
   if not await wait_state("chapter"):push_error("Boss fixture load failed");return
   game.hud.action.emit("chapter_begin",null);await ticks(8)
   if not is_instance_valid(game.active_boss):push_error("Boss missing");return
   game.active_boss.set_physics_process(false);aim(game.active_boss.global_position+Vector3.UP*1.7)
  5:
   var target:Vector3=game.world.inertia_system.target_position("ward")
   for i in range(3):aim(target);await ticks(2)
   if not await align("ward"):push_error("Ward alignment not reached");return
   game.hud.action.emit("inertia",null)
   if not game.active_boss.inertia_exposed:push_error("Ward action failed");return
   game.world.inertia_system.set_physics_process(false)
   aim(game.active_boss.global_position+Vector3.UP*1.7)
  6:
   var boss=game.active_boss;boss._enter_seek()
   var d:Vector3=game.player.global_position-boss.global_position;d.y=0
   boss._begin_attack(boss._select_attack(d.length()),d)
   aim(boss.global_position+Vector3.UP*1.3)
  7:
   game.hud.action.emit("pause",null);game.hud.action.emit("settings",null);game.hud.action.emit("language","ar");game.hud.action.emit("settings_back",null);game.hud.action.emit("resume",null)
   await ticks(3)
  8:
   game.hud.show_cinder_choice("يمكن لجدول المحرك أن يشمل المنتظرين. اختر إيقاعاً موزعاً أو احتياطي الحركة.")
 await frames(6)
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"state":game.state,"screen":game.hud.screen,"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_8:select(e.physical_keycode-KEY_0)
