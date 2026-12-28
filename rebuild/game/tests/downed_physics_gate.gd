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
 game.campaign.restart();check(game.campaign.save_at(),"actual valid starting checkpoint for retry");game._start_chapter();await ticks(8);game._action("chapter_begin");await ticks(30)
 # Low-health fixture. Enemy AI supplies the actual lethal strike, not QA.
 game.player.health=1.0
 var foe:Node3D=game._spawn_enemy("patrol",game.player.global_position+Vector3(0,0,-1.7))
 var waited:=0
 while game.state=="play" and waited<600:
  await physics_frame;waited+=1
 check(game.state=="downed" and game.player.health<=0.0,"actual enemy takes down low-health player")
 await process_frame;await process_frame
 check(game.live.process_mode==Node.PROCESS_MODE_DISABLED and not game.player.active,"physics stops at deferred safe boundary")
 var saved_pos:Vector3=game.player.global_position
 await ticks(30)
 check(game.player.global_position==saved_pos,"downed player cannot move while retry screen open")
 game._action("chapter_begin");await ticks(10)
 check(game.state=="chapter" and game.player.health>0.0,"retry restores briefing at checkpoint")
 game._action("chapter_begin");await ticks(35)
 check(game.state=="play" and game.player.health>0.0 and game.live.process_mode==Node.PROCESS_MODE_INHERIT,"retry creates active fresh sector")
 check(is_instance_valid(game.player) and game.player.is_on_floor(),"retried player grounded")
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("DOWNED_PHYSICS_GATE ",checks-failures,"/",checks," ticks_to_death=",waited)
 quit(0 if failures==0 else 1)
