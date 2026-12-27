extends SceneTree
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func _initialize()->void:call_deferred("run")
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await ticks(6)
 for spec in [{"chapter":9,"action":"afterlight_begin","kind":"afterlight_arrival","lang":"en","decision":""},{"chapter":11,"action":"harbor_begin","kind":"harbor_arrival","lang":"ar","decision":"transmit"}]:
  game.campaign.restore({"version":1,"chapter":spec.chapter,"ending":"awaken","afterlight_decision":spec.decision,"upgrades":{},"scrap":22,"has_checkpoint":true,"language":spec.lang})
  game.campaign.save_at();game._action("continue");await ticks(3)
  game._action(spec.action);await ticks(8)
  while game.state=="loading":await process_frame
  check(game.state=="cinematic" and game.cinematic_kind==spec.kind and game.cinematic_camera.current,"real arrival begins "+spec.kind)
  var saved:Dictionary=game.campaign.snapshot()
  var start:Vector3=game.cinematic_camera.global_position
  check(not game.player.active and game.cinematic_duration==8.0,"arrival controls locked without changing saves")
  game._tick_cinematic(4.0)
  check(game.cinematic_camera.global_position.distance_to(start)>2.0 and game.cinematic_last_caption>=2,"camera pans, synchronized captions advance")
  check(game.campaign.snapshot()==saved,"cinematic does not modify progress")
  if spec.lang=="en":game._action("cinematic_skip")
  else:game._tick_cinematic(9.0)
  await ticks(4)
  check(game.state=="chapter" and game.player.camera.current and not is_instance_valid(game.cinematic_camera),"restores exact play camera to briefing")
  game._action("chapter_begin");await ticks(6)
  check(game.state=="play" and game.player.active,"normal brief begins gameplay")
  game._action("pause");game._action("menu");await ticks(3)
 game.queue_free();await process_frame;await process_frame;OS.delay_msec(750);await process_frame
 print("ARRIVAL_CINEMATIC_GATE ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
