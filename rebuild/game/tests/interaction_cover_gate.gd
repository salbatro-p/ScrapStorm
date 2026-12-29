extends SceneTree
## Production interaction path, controlled cover fixture, not a campaign replay.
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for i in n:await physics_frame
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await frames(8)
 game.campaign.restart();game.campaign.chapter=1;game._start_chapter();await frames(5);game.hud.action.emit("chapter_begin",null);await frames(5)
 game.set_physics_process(false);game.player.set_physics_process(false)
 game.player.global_position=Vector3(0,100,0)
 var relay=game.mission_markers[0]
 relay.global_position=Vector3(0,100,-2.5)
 var wall:=StaticBody3D.new();wall.collision_layer=1;wall.collision_mask=0
 var box:=BoxShape3D.new();box.size=Vector3(4.,3.,.3)
 var shape:=CollisionShape3D.new();shape.shape=box;wall.add_child(shape);game.live.add_child(wall);wall.global_position=Vector3(0,101,-1.25);await frames(4)
 check(game._nearest_interaction()!=relay,"solid wall suppresses relay prompt")
 game._interact()
 check(game.campaign.progress==0 and not relay.completed,"relay inaccessible through wall, no progress")
 check(game.campaign.scrap==0,"no resource reward through cover")
 wall.global_position.x=7.;await frames(4)
 check(game._nearest_interaction()==relay,"unobstructed relay reachable")
 game._interact()
 check(game.campaign.progress==1 and relay.completed,"normal relay interaction increments once")
 check(game.campaign.scrap==5,"normal resource reward exactly once")
 game._on_mission_complete()
 var exit=game.exit_marker
 exit.global_position=Vector3(0,100,-2.5);wall.global_position.x=0.;await frames(4)
 check(game._nearest_interaction()!=exit,"solid wall suppresses transit prompt")
 wall.global_position.x=7.;await frames(4)
 check(game._nearest_interaction()==exit,"accessible transit prompt")
 print("INTERACTION_COVER_GATE ",checks-failures,"/",checks)
 game.queue_free();await process_frame;quit(1 if failures else 0)
