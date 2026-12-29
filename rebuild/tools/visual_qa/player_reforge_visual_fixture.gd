extends Node
const Main=preload("res://main.tscn")
var game
var path:String
func _ready()->void:
 path=OS.get_cmdline_user_args()[0]
 game=Main.instantiate();add_child(game)
 for i in range(5):await get_tree().process_frame
 game.campaign.graphics="performance";game.campaign.restart();game._start_chapter()
 while game.state=="loading":await get_tree().process_frame
 game._action("chapter_begin")
 for i in range(35):await get_tree().physics_frame
 await capture("fpp")
 game.player.animate_attack("magnet")
 for i in range(10):await get_tree().physics_frame
 await capture("fpp-ability")
 game.player.set_perspective("tpp")
 for i in range(30):await get_tree().physics_frame
 game.player.touch_move=Vector2(1,0)
 for i in range(35):await get_tree().physics_frame
 await capture("tpp-strafe")
 game.player.touch_move=Vector2.ZERO
 get_tree().quit()
func capture(label:String)->void:
 await RenderingServer.frame_post_draw
 var result:=get_viewport().get_texture().get_image().save_png(path+"-"+label+".png")
 print("RENDER_CAPTURE ",label," result=",result)
