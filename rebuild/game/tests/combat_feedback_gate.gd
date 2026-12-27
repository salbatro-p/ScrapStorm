extends SceneTree
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func ticks(n:int)->void:
 for i in n:await physics_frame
func _initialize()->void:call_deferred("run")
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await ticks(8)
 game.campaign.restart();game._start_chapter();await ticks(5);game._action("chapter_begin");await ticks(5)
 var cross:Control=game.hud._hud["crosshair"]
 check(cross.hit_kind=="" and not cross.is_processing(),"idle reticle has no per-frame workload")
 var support:Node3D
 for obj in get_nodes_in_group("destructible"):
  if bool(obj.get_meta("story_support",false)):support=obj;break
 check(is_instance_valid(support),"fixture actual story support")
 var start:float=float(support.get_meta("hp"))
 check(not game._damage_target(support,-1,support.global_position) and float(support.get_meta("hp"))==start and cross.hit_kind=="","invalid strike never confirms")
 check(game._damage_target(support,15,support.global_position) and float(support.get_meta("hp"))==start-15.0 and cross.hit_kind=="hit","actual destructible damage confirms")
 check(game._damage_target(support,999,support.global_position) and cross.hit_kind=="break","actual destruction confirms")
 check(not game._damage_target(support,999,support.global_position),"duplicate destruction cannot confirm")
 cross.confirm("guard");check(cross.hit_kind=="break","high-priority break not hidden by simultaneous guard")
 cross._process(.45);check(cross.hit_kind=="" and not cross.is_processing(),"fade returns to idle processing state")
 var enemy:Node3D=game._spawn_enemy("patrol",game.player.global_position+Vector3(0,0,-3))
 await ticks(25)
 var old:float=enemy.health
 check(game._damage_target(enemy,5,enemy.global_position) and is_equal_approx(enemy.health,old-5.0) and cross.hit_kind=="hit","real actor damage confirms")
 var guarded:Node3D=game._spawn_enemy("silence",game.player.global_position+Vector3(4,0,0))
 # The freshly spawned Silence has the production omnidirectional barrier.
 await ticks(1)
 cross._process(1.0)
 var guard_before:float=guarded.health
 check(game._damage_target(guarded,10.0,guarded.global_position) and is_equal_approx(guard_before-guarded.health,4.0) and cross.hit_kind=="guard","production barrier reduces damage and shows resistance")
 var plain:=Node3D.new();game.live.add_child(plain)
 cross._process(1.0);check(not game._damage_target(plain,20,plain.global_position) and cross.hit_kind=="","world contact cannot display hit")
 cross.confirm("guard");check(cross.hit_kind=="guard","resisted hit distinct shape state")
 cross.confirm("hit");check(cross.hit_kind=="hit","full hit supersedes guard")
 game._action("pause");check(game.hud._hud.get("crosshair")==null,"no combat signal when paused")
 game._action("resume");check(game.hud._hud["crosshair"].hit_kind=="","resume never replays stale hit")
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame;print("COMBAT_FEEDBACK_GATE ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
