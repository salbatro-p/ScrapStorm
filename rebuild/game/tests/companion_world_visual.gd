extends SceneTree
## Render actual scene, not a concept image or debug geometry.
const Main=preload("res://main.tscn")
var game
var out:String
func _initialize()->void:call_deferred("run")
func snap(name:String)->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out+"/"+name+".png")
func run()->void:
 out=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
 game=Main.instantiate();root.add_child(game)
 for i in 5:await process_frame
 game.campaign.restart();game.campaign.graphics="performance";game.campaign.chapter=3;game._start_chapter()
 while game.state=="loading":await process_frame
 game._action("chapter_begin");game.hud.action.emit("camera","tpp")
 for i in 55:await physics_frame
 await snap("escort")
 game.player.touch_move=Vector2(0,-.75)
 for i in 90:await physics_frame
 game.player.touch_move=Vector2.ZERO
 await snap("regroup")
 print("COMPANION_RENDER state=",game.companion_brain.state," at=",game.companion.global_position," player=",game.player.global_position)
 quit()
