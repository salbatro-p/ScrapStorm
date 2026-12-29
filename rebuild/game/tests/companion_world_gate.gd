extends SceneTree
const Main=preload("res://main.tscn")
var checks:=0
var fail:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:fail+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 var game=Main.instantiate();root.add_child(game);await frames(8)
 game.campaign.restart();game.campaign.chapter=3
 game._start_chapter()
 await frames(8);game.hud.action.emit("chapter_begin",null);await frames(35)
 var p=game.player;var c=game.companion;var b=game.companion_brain
 ck(game.state=="play" and is_instance_valid(c) and b!=null,"actual production chapter spawns companion")
 if is_instance_valid(c) and b!=null:
  ck(b.clear_at(c.global_position),"companion spawn is clear in the real sector")
  var start:Vector3=c.global_position
  var start_p:Vector3=p.global_position
  p.touch_move=Vector2(0,-.7)
  var max_step:=0.0;var collisions:=0
  for i in 180:
   var prev:Vector3=c.global_position
   await physics_frame
   max_step=maxf(max_step,c.global_position.distance_to(prev))
   if not b.clear_at(c.global_position):collisions+=1
  p.touch_move=Vector2.ZERO
  ck(start_p.distance_to(p.global_position)>2.0,"player moves within real world")
  ck(c.global_position.distance_to(start)>.5 and max_step<.12 and collisions==0,"companion follows by bounded collision-aware motion")
  game.hud.action.emit("pause",null);var paused:Vector3=c.global_position;await frames(30)
  ck(c.global_position==paused,"real pause freezes companion")
  game.hud.action.emit("resume",null);await frames(30)
  ck(game.campaign.chapter==3,"companion cannot change chapter or grant progress")
 print("COMPANION_WORLD_GATE ",checks-fail,"/",checks)
 game.queue_free();await process_frame;quit(1 if fail else 0)
