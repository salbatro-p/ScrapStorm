extends SceneTree
## Actual Main/HUD, native renderer; screenshot evidence not an external mockup.
## HUD actions drive navigation, real InputEvents drive look/locomotion.
const Main=preload("res://main.tscn")
var game
var output:String
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for i in n:await process_frame
func tick(n:int)->void:
 for i in n:await physics_frame
func state_is(s:String)->bool:
 for i in 500:
  if game.state==s:return true
  await process_frame
 print("CAPTURE_STATE_TIMEOUT ",s," actual ",game.state);return false
func capture(label:String)->void:
 await RenderingServer.frame_post_draw
 var result:=root.get_texture().get_image().save_png(output+"/"+label+".png")
 print("CAPTURE ",label," ",result)
func action(n:String,v:Variant=null)->void:game.hud.action.emit(n,v)
func touch(index:int,pos:Vector2,pressed:bool)->void:
 var event:=InputEventScreenTouch.new();event.index=index;event.position=pos;event.pressed=pressed;Input.parse_input_event(event)
func drag(index:int,at:Vector2,from:Vector2)->void:
 var event:=InputEventScreenDrag.new();event.index=index;event.position=at;event.relative=at-from;Input.parse_input_event(event)
func run()->void:
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output)
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await frames(8)
 await capture("01-title")
 action("settings");await frames(4);await capture("02-settings-en")
 action("language","ar");await frames(4);await capture("03-settings-ar")
 action("language","en");action("settings_back");await frames(4)
 game.campaign.graphics="performance";action("new_game")
 if not await state_is("cinematic"):quit(1);return
 await frames(90);await capture("04-opening")
 action("cinematic_skip")
 if not await state_is("chapter"):quit(1);return
 await frames(3);await capture("05-briefing")
 action("chapter_begin");await tick(35);await capture("06-fpp")
 # Player motion through the same touch input path as Android.
 var origin:=Vector2(110,550);touch(0,origin,true);drag(0,origin+Vector2(0,-53),origin);await tick(35);touch(0,origin+Vector2(0,-53),false);await tick(8)
 action("pulse");await tick(5);await capture("07-compress")
 action("camera","tpp");await tick(35)
 touch(0,origin,true);drag(0,origin+Vector2(52,0),origin);await tick(30);await capture("08-tpp-strafe");touch(0,origin+Vector2(52,0),false)
 action("pause");await frames(4);await capture("09-pause")
 action("settings");action("language","ar");await frames(4);await capture("10-live-settings-ar")
 action("settings_back");action("resume");await frames(4);await capture("11-play-ar")
 print("REFORGE_CAPTURE_DONE state=",game.state," pos=",game.player.global_position)
 game.queue_free();await process_frame;quit()
