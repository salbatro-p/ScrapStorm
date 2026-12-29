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
 game.player.set_perspective("tpp")
 for i in range(30):await get_tree().physics_frame
 await capture("tpp-rear")
 game.player.touch_move=Vector2(1,0)
 for i in range(35):await get_tree().physics_frame
 await capture("tpp-strafe")
 game.player.touch_move=Vector2.ZERO
 for i in range(30):await get_tree().physics_frame
 # Independent near inspection camera with the actual actor and game world,
 # not a change to the shipping shoulder-camera distance.
 game.campaign.graphics="quality";game._apply_runtime_preferences();game.hud.hide()
 var player=game.player
 var cam:=Camera3D.new();game.add_child(cam);cam.fov=48;cam.near=.05
 var origin:Vector3=player.global_position
 var forward:Vector3=-player.avatar.global_basis.z
 var right:Vector3=player.avatar.global_basis.x
 cam.global_position=origin+forward*2.3+right*1.15+Vector3(0,1.16,0)
 cam.look_at(origin+Vector3(0,1.06,0));cam.current=true
 for i in range(3):await get_tree().process_frame
 await capture("inspection-front")
 cam.global_position=origin-forward*2.3+right*1.15+Vector3(0,1.16,0);cam.look_at(origin+Vector3(0,1.06,0))
 for i in range(3):await get_tree().process_frame
 await capture("inspection-rear")
 get_tree().quit()
func capture(label:String)->void:
 await RenderingServer.frame_post_draw
 var result:=get_viewport().get_texture().get_image().save_png(path+"-"+label+".png")
 print("RENDER_CAPTURE ",label," result=",result)
