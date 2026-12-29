extends SceneTree
## Desktop touchscreen/Android hybrid input. Production Main handles actual events.
const Main=preload("res://main.tscn")
var game
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for i in n:await physics_frame
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func mouse(device:int,pressed:bool)->void:
 var e:=InputEventMouseButton.new();e.device=device;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed;e.position=Vector2(120,540)
 game._unhandled_input(e)
func touch(pressed:bool,at:Vector2)->void:
 var e:=InputEventScreenTouch.new();e.index=0;e.device=0;e.position=at;e.pressed=pressed;Input.parse_input_event(e)
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await frames(6)
 game.campaign.restart();game._start_chapter();await frames(5);game.hud.action.emit("chapter_begin",null);await frames(5)
 for e in get_nodes_in_group("enemy"):e.set_physics_process(false)
 ck(game.state=="play" and not game.touch_enabled,"desktop gameplay fixture")
 var energy:float=game.player.energy;var yaw:float=game.player.yaw
 mouse(InputEvent.DEVICE_ID_EMULATION,true);ck(not game.attack_hold,"touch-generated mouse press never begins attack");await frames(6)
 ck(game.cooldowns.arc==0. and game.player.energy>=energy-.001,"touch emulation never consumes charge")
 mouse(InputEvent.DEVICE_ID_EMULATION,false)
 var origin:=Vector2(108,550);touch(true,origin);var drag:=InputEventScreenDrag.new();drag.index=0;drag.position=origin+Vector2(0,-45);drag.relative=Vector2(0,-45);Input.parse_input_event(drag);await frames(12)
 ck(game.player.touch_move.length()>.1 and game.move_touch==0,"real touch still controls movement")
 ck(not game.attack_hold,"real moving finger not converted into attack")
 touch(false,origin+Vector2(0,-45));await frames(3);ck(game.player.touch_move==Vector2.ZERO and game.move_touch==-1,"real touch release")
 mouse(InputEvent.DEVICE_ID_MOUSE,true);ck(game.attack_hold,"physical desktop left click still attacks")
 mouse(InputEvent.DEVICE_ID_EMULATION,false);ck(game.attack_hold,"synthetic release cannot cancel physical attack")
 mouse(InputEvent.DEVICE_ID_MOUSE,false);ck(not game.attack_hold,"physical mouse release stops attack")
 print("HYBRID_POINTER_GATE ",checks-fails,"/",checks)
 game.queue_free();await process_frame;await create_timer(.25).timeout;quit(1 if fails else 0)
