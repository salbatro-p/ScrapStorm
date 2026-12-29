extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var passes:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 if ok:passes+=1
 else:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 var game=Main.instantiate();root.add_child(game);await frames(5)
 game.campaign.restart()
 for chapter in range(3,22):
  game.campaign.chapter=chapter
  game._start_chapter();await frames(8);game.hud.action.emit("chapter_begin",null);await frames(30)
  var c=game.companion;var b=game.companion_brain
  ck(is_instance_valid(c) and b!=null and b.clear_at(c.global_position),"chapter %d companion clearance"%chapter)
  ck(c.global_position.distance_to(game.player.global_position)<4.8,"chapter %d near player"%chapter)
 print("COMPANION_SECTOR_GATE ",passes,"/",passes+failures)
 game.queue_free();await process_frame;quit(1 if failures else 0)
