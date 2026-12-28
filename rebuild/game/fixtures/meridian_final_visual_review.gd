extends Node3D
## Actual final production Meridian scene used without replacing assets at
## runtime. Camera-only diagnostic poses and the separately identified powered
## sequence; not a human playthrough.
const Main=preload("res://main.tscn")
const Layout=preload("res://world/meridian_prism_layout.gd")
const POSES=[
 [Vector3(0,1.75,44),Vector3(0,6,-35)],
 [Vector3(15,1.75,10),Vector3(0,8,-35)],
 [Vector3(-10,1.75,-20),Vector3(0,13,-35)],
 [Vector3(2,1.75,24),Vector3(6,0,18)],
 [Vector3(30,8,18),Vector3(0,10,-35)],
 [Vector3(-18,1.75,22.4),Vector3(-18,1.9,20)]
]
var game:Node
var cam:Camera3D
var stage:=0
var busy:=false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.restore({"version":1,"chapter":14,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","has_checkpoint":true,"upgrades":{},"graphics":"performance"})
 game._start_chapter()
 for i in 1200:
  if game.state=="chapter":break
  await get_tree().process_frame
 if game.state!="chapter":print("MERIDIAN_FINAL_ERROR no world");return
 game._set_state("pause");game.set_process(false);game.hud.hide()
 game.player.avatar.hide();game.player.first_person_gear.hide()
 cam=Camera3D.new();cam.near=.08;cam.far=260;cam.fov=68;game.add_child(cam);cam.make_current()
 print("MERIDIAN_FINAL_BOOT")
func _input(e:InputEvent)->void:
 if busy or not e is InputEventKey or not e.pressed or e.echo:return
 if e.physical_keycode==KEY_F1:busy=true;sample()
func powered_route()->void:
 game._set_state("play")
 for enemy in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(enemy):enemy.set_physics_process(false)
 var prism:Node=game.world.prism_system
 for id in Layout.ORDER:
  var attempts:=0
  while int(prism.orientations[id])!=int(Layout.SOLUTION[id]) and attempts<3:
   attempts+=1;prism.request_turn(id)
   for i in 50:
    await get_tree().physics_frame
    if not prism.turns.has(id):break
 prism.refresh_route()
 game._set_state("pause")
func sample()->void:
 if stage>=14:busy=false;return
 var pose:=stage%6;var high:=stage>=6 and stage<12
 if stage==12:await powered_route()
 if stage>=12:pose=5 if stage==12 else 1
 game.campaign.graphics="quality" if high else "performance";game._apply_runtime_preferences()
 cam.position=POSES[pose][0];cam.look_at(POSES[pose][1])
 for i in 12:await RenderingServer.frame_post_draw
 print("MERIDIAN_FINAL_FRAME ",JSON.stringify({"id":stage,"pose":pose,"profile":game.campaign.graphics,"powered":stage>=12,"solved":game.world.prism_system.solved,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}))
 stage+=1;busy=false
