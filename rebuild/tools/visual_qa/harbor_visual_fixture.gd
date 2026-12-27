extends Node
const Main=preload("res://main.tscn")
var game
var busy:=false
func ticks(n:int)->void:
 for i in n:await get_tree().physics_frame
func _ready()->void:
 game=Main.instantiate();add_child(game);await ticks(6)
 game.campaign.restart();game.campaign.ending="awaken";game.campaign.afterlight_decision="transmit";game.campaign.chapter=11;game.campaign.graphics="quality"
 game._show_archive_outcome();select(0)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func move_fixture(p:Vector3)->void:
 game.player.global_position=p+Vector3.UP*.2;game.player.velocity=Vector3.ZERO;await ticks(5)
func freeze_enemies()->void:
 for n in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(n):n.process_mode=Node.PROCESS_MODE_DISABLED
func walk(goal:Vector3)->void:
 for i in range(220):
  var p:Vector3=game.player.global_position
  var d:=Vector2(goal.x-p.x,goal.z-p.z)
  if d.length()<.5:break
  var v:Vector3=game.player.global_basis.inverse()*Vector3(d.x,0,d.y).normalized()
  game.player.touch_move=Vector2(v.x,v.z);await get_tree().physics_frame
 game.player.touch_move=Vector2.ZERO;await ticks(2)
func select(stage:int)->void:
 if busy:return
 busy=true
 if stage==0:game._show_archive_outcome()
 elif stage==1:
  game._action("harbor_begin");while game.state=="loading":await get_tree().process_frame
  if game.state=="cinematic":game._tick_cinematic(3.4);await ticks(2)
 elif stage==2:
  if game.state=="cinematic":game._action("cinematic_skip");await ticks(2)
  game._action("chapter_begin");await ticks(6);freeze_enemies()
  aim(Vector3(-17,2.1,22));await ticks(3)
 elif stage==3:
  var m:Node3D=game.forge_markers.span_a
  await move_fixture(m.global_position+Vector3(0,0,3.0));aim(m.global_position+Vector3.UP*1.26);await ticks(4)
 elif stage==4:
  game._action("forge");await ticks(30);game.world.forge_system.set_physics_process(false)
 elif stage==5:
  game.world.forge_system.set_physics_process(true);await ticks(46)
  var survey:Node3D=game.forge_markers.span_a
  await walk(survey.global_position);game._action("interact");await ticks(3)
 elif stage==6:
  game.campaign.chapter=13;game.campaign.progress=0;game._start_chapter();while game.state=="loading":await get_tree().process_frame
  game._action("chapter_begin");await ticks(6)
  var e:Node3D=game.active_boss
  await move_fixture(e.global_position+Vector3(-2,0,7.4));aim(e.global_position+Vector3.UP*1.2);await ticks(3)
  game._action("camera","tpp");await ticks(24);freeze_enemies()
 elif stage==7:
  game.campaign.graphics="performance";game._apply_runtime_preferences()
  game._action("camera","fpp");await ticks(26);aim(game.active_boss.global_position+Vector3.UP*1.2);await ticks(4)
 elif stage==8:
  game._action("pause");game._action("archive");await ticks(3);game.hud._dispatch("archive_filter","relic");await ticks(3)
 elif stage==9:
  game.campaign.language="ar";game.hud.set_language("ar");game.hud.show_archive(game.campaign.archive_entries(game.ECHOES));await ticks(3)
 await RenderingServer.frame_post_draw
 var fw:Dictionary={}
 if is_instance_valid(game.world) and is_instance_valid(game.world.forge_system):
  fw=game.world.forge_system.states.duplicate()
 print("PROFILE_STAGE ",stage," ",JSON.stringify({"stage":stage,"state":game.state,"chapter":game.campaign.chapter+1,"progress":game.campaign.progress,"forge":fw,"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:select(e.physical_keycode-KEY_0)
