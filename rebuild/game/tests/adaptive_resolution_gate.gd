extends SceneTree
const Governor=preload("res://gameplay/adaptive_resolution.gd")
const Main=preload("res://main.tscn")
var checks:=0
var fail:=0
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fail+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func _initialize()->void:call_deferred("run")
func run()->void:
 var g=Governor.new();g.configure(.65)
 check(is_equal_approx(g.evaluate(18),.65),"single slow window does not resize")
 check(is_equal_approx(g.evaluate(18),.60),"two slow windows reduce one step")
 check(is_equal_approx(g.evaluate(15),.60),"next step waits")
 check(is_equal_approx(g.evaluate(15),.55),"bounded low")
 for i in 40:g.evaluate(6)
 check(is_equal_approx(g.scale,.55),"never smaller than floor")
 for i in 4:g.evaluate(60)
 check(is_equal_approx(g.scale,.55),"no premature recovery")
 check(is_equal_approx(g.evaluate(60),.60),"five fast windows recover one step")
 for i in 20:g.evaluate(60)
 check(is_equal_approx(g.scale,.65),"never exceeds configured cap")
 g.configure(.60);g.evaluate(14);g.reset_window()
 check(is_equal_approx(g.evaluate(14),.60),"pause breaks a slow streak")
 check(is_equal_approx(g.evaluate(14),.55),"fresh sustained slow streak")
 for i in 24:g.evaluate(35)
 check(is_equal_approx(g.scale,.55),"normal fluctuation no oscillation")
 g.configure(.60);g.evaluate(8);g.evaluate(float("nan"))
 check(is_equal_approx(g.scale,.60),"invalid samples ignored")
 g.configure(.65);g.tick(1,true)
 for i in range(1,41):g.tick(i*100_000+1,true)
 check(is_equal_approx(g.scale,.60),"actual wall-clock synthetic 10 FPS sample")
 var game=Main.instantiate();root.add_child(game)
 for i in 6:await process_frame
 game.campaign.graphics="performance";game.campaign.restart();game._start_chapter()
 for i in 7:await process_frame
 game._action("chapter_begin");await physics_frame
 var p=game.player.global_position;var rect:Rect2=game.hud._safe_rect;var viewport:Vector2=root.get_visible_rect().size
 var buttons:Array=[]
 for b in game.hud._buttons:buttons.append(Rect2(b.position,b.size))
 root.scaling_3d_scale=.55
 await process_frame
 check(game.hud._safe_rect==rect and root.get_visible_rect().size==viewport,"3D scaling keeps native HUD and viewport coordinates")
 var after:Array=[]
 for b in game.hud._buttons:after.append(Rect2(b.position,b.size))
 check(buttons==after,"all button geometry unchanged")
 check(p.distance_to(game.player.global_position)<.45,"no player transform write")
 game._action("pause");game._action("settings");game._action("graphics","quality")
 check(is_equal_approx(root.scaling_3d_scale,1.0),"Quality restores native 3D resolution")
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("ADAPTIVE_RESOLUTION_GATE ",checks-fail,"/",checks);quit(1 if fail else 0)
