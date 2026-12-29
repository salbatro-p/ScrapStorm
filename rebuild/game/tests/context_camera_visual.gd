extends SceneTree
## Capture actual Godot-rendered frames under production touch movement and HUD camera action.
const Main=preload("res://main.tscn")
var game
var count:=0
var out:String
func _initialize()->void:call_deferred("run")
func frame_capture()->void:
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out+"/frame-%04d.png"%count)
 count+=1
func snaploop(n:int)->void:
 for i in range(n):await frame_capture()
func touch(pressed:bool,at:Vector2)->void:
 var e:=InputEventScreenTouch.new();e.index=0;e.position=at;e.pressed=pressed;Input.parse_input_event(e)
func run()->void:
 out=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
 game=Main.instantiate();root.add_child(game);for i in 5:await process_frame
 game.campaign.graphics="performance";game.campaign.restart();game._start_chapter()
 while game.state=="loading":await process_frame
 game._action("chapter_begin")
 for i in 20:await physics_frame
 # Actual right strike and secondary tool are played before camera transition.
 await snaploop(12)
 game.hud.action.emit("magnet",null);await snaploop(40)
 await snaploop(50)
 var at:=Vector2(110,550)
 touch(true,at);var drag:=InputEventScreenDrag.new();drag.index=0;drag.position=at+Vector2(0,-38);drag.relative=Vector2(0,-38);Input.parse_input_event(drag)
 await snaploop(8)
 game.hud.action.emit("camera","tpp");await snaploop(32)
 game.hud.action.emit("camera","fpp");await snaploop(32)
 touch(false,at+Vector2(0,-38));await snaploop(15)
 print("NATIVE_TRANSITION_CAPTURE frames=",count," camera=",game.player.camera_mode," blend=",game.player.camera_blend," state=",game.state)
 quit()
