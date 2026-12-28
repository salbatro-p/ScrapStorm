extends Node3D
## Actual production scene, actual live clock and solved route. Camera is
## diagnostic only, gameplay is not claimed to be a human playthrough.
const Main=preload("res://main.tscn")
const Layout=preload("res://world/meridian_prism_layout.gd")
var game:Node
var cam:Camera3D
var stage:=0
var busy:=false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.touch_enabled=true;game.hud.set_touch_controls(true)
 game.campaign.restore({"version":1,"chapter":14,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","has_checkpoint":true,"upgrades":{},"graphics":"performance"})
 game._start_chapter()
 for i in 1200:
  if game.state=="chapter":break
  await get_tree().process_frame
 if game.state!="chapter":print("LIVE_FLOW_ERROR sector");return
 game._set_state("play");game.set_process(false);game.hud.hide()
 game.player.avatar.hide();game.player.first_person_gear.hide()
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 cam=Camera3D.new();cam.near=.08;cam.far=260;cam.fov=68;game.add_child(cam);cam.make_current()
 var prism:Node=game.world.prism_system
 for id in Layout.ORDER:
  var attempts:=0
  while int(prism.orientations[id])!=int(Layout.SOLUTION[id]) and attempts<3:
   attempts+=1;prism.request_turn(id)
   for i in 50:
    await get_tree().physics_frame
    if not prism.turns.has(id):break
 prism.refresh_route()
 cam.position=Vector3(-18,1.75,22.4);cam.look_at(Vector3(-18,1.9,20))
 print("LIVE_FLOW_BOOT solved=",prism.solved)
func _input(e:InputEvent)->void:
 if busy or not e is InputEventKey or not e.pressed or e.echo:return
 if e.physical_keycode==KEY_F1:busy=true;sample()
func sample()->void:
 if stage>=8:busy=false;return
 var prism:Node=game.world.prism_system
 if stage==4:game._set_state("pause")
 elif stage==6:
  game._set_state("play")
  game.campaign.graphics="quality";game._apply_runtime_preferences()
 for i in 30:await get_tree().physics_frame
 for i in 5:await RenderingServer.frame_post_draw
 print("LIVE_FLOW_FRAME ",JSON.stringify({"id":stage,"clock":prism.signal_clock,"profile":game.campaign.graphics,"solved":prism.solved,"state":game.state,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}))
 stage+=1;busy=false
