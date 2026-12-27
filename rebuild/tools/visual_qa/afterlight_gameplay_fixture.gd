extends Node
const Main=preload("res://main.tscn")
var game
var busy:=false
var hold_visual:=false
func ticks(n:int)->void:
 for i in n:await get_tree().physics_frame
func _ready()->void:
 game=Main.instantiate();add_child(game);await ticks(6)
 game.campaign.restart();game.campaign.ending="awaken";game.campaign.chapter=9;game.campaign.graphics="quality"
 game._show_afterlight_offer();select(0)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func move_fixture(p:Vector3)->void:
 game.player.global_position=p+Vector3.UP*.18;game.player.velocity=Vector3.ZERO
 await ticks(4)
func frozen_enemies()->void:
 for n in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(n):n.process_mode=Node.PROCESS_MODE_DISABLED
func select(stage:int)->void:
 if busy:return
 busy=true
 if hold_visual:
  game._set_state("play")
  # State helper cancels Thread only when leaving play.
  hold_visual=false
 if stage==0:
  game._show_afterlight_offer()
 elif stage==1:
  game._action("afterlight_begin");while game.state=="loading":await get_tree().process_frame
 elif stage==2:
  game._action("chapter_begin");await ticks(6);frozen_enemies()
  aim(Vector3(-23,4.5,22));await ticks(3)
 elif stage==3:
  var marker:Node3D=game.mission_markers[0]
  await move_fixture(marker.global_position+Vector3(0,0,2.5))
  aim(game._thread_center(marker));await ticks(3);game._action("pulse");await ticks(8)
  game._action("thread");await ticks(24)
  # Hold the actual effect mid-channel for a stable physical-frame capture.
  game.set_physics_process(false);game.player.active=false;hold_visual=true
 elif stage==4:
  game.set_physics_process(true);game.player.active=true;await ticks(72)
  game._action("interact");await ticks(3)
 elif stage==5:
  # QA shot of actual second chapter and new guardian; not a playthrough.
  game.campaign.chapter=11;game.campaign.progress=0;game._start_chapter();while game.state=="loading":await get_tree().process_frame
  game._action("chapter_begin");await ticks(8)
  var e:Node3D=game.active_boss
  await move_fixture(e.global_position+Vector3(0,0,7.0));aim(game._thread_center(e));await ticks(3)
  game._action("camera","tpp");await ticks(28)
  aim(game._thread_center(e));await ticks(3)
  frozen_enemies()
 elif stage==6:
  game.campaign.language="ar";game.hud.set_language("ar");game._refresh_live_language();game._refresh_hud()
 elif stage==7:
  game.campaign.language="en";game.hud.set_language("en");game._refresh_live_language()
  game._action("camera","fpp");await ticks(26);aim(game._thread_center(game.active_boss));await ticks(3)
  game._apply_runtime_preferences();game.campaign.graphics="performance";game._apply_runtime_preferences();await ticks(15)
 await RenderingServer.frame_post_draw
 print("PROFILE_STAGE ",stage," ",JSON.stringify({"stage":stage,"state":game.state,"chapter":game.campaign.chapter+1,"language":game.campaign.language,"progress":game.campaign.progress,"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),"thread":game.thread_elapsed,"actual_render":Engine.get_frames_drawn()}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_7:select(e.physical_keycode-KEY_0)
