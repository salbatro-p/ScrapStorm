extends SceneTree
const Main=preload("res://main.tscn")
var n:=0
var fails:Array[String]=[]
var game
var nav_draws:=0
var arrow_draws:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func ticks(a:int)->void:
 for i in a:await process_frame
func actual_bearing()->float:
 var offset:Vector3=game.player.global_basis.inverse()*(game._direction_waypoint.global_position-game.player.global_position)
 return atan2(offset.x,-offset.z)
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 game._action("new_game");await ticks(8)
 if game.state=="cinematic":game._action("cinematic_skip");await ticks(8)
 if game.state=="chapter":game._action("chapter_begin")
 await ticks(20)
 check(game.state=="play","real game")
 for foe in get_nodes_in_group("enemy"):foe.queue_free()
 await process_frame
 game._refresh_hud()
 game.hud_timer=1000.0
 var nav:Control=game.hud._hud.nav
 var reticle:Control=game.hud._hud.crosshair
 check(is_instance_valid(game._direction_waypoint) and nav.visible and is_instance_valid(nav.arrow),"real world waypoint and new static arrow")
 if not nav.visible:game.queue_free();await process_frame;quit(1);return
 var frame_id:int=game.hud._frame.get_instance_id()
 var nav_id:int=nav.get_instance_id();var arrow_id:int=nav.arrow.get_instance_id()
 var old_caption:String=game.hud._hud.sector.text
 var world_direction:float=game.player.yaw+PI*.35
 game.hud.confirm_incoming(world_direction,game.player.yaw,false)
 await ticks(3)
 nav.draw.connect(func():nav_draws+=1)
 nav.arrow.draw.connect(func():arrow_draws+=1)
 var max_waypoint_error:=0.0;var max_reticle_error:=0.0
 for view in ["fpp","tpp"]:
  game.player.set_perspective(view)
  for i in range(12):
   game.player.look(Vector2(23 if view=="fpp" else -27,0))
   # The production render-frame path runs immediately after the input.
   game._process(1.0/60.0)
   var expect:=actual_bearing()
   var nav_error:=absf(wrapf(nav.bearing-expect,-PI,PI))
   var threat_error:=absf(wrapf(reticle.relative_threat_angle(world_direction)-wrapf(game.player.yaw-world_direction,-PI,PI),-PI,PI))
   max_waypoint_error=maxf(max_waypoint_error,nav_error);max_reticle_error=maxf(max_reticle_error,threat_error)
   check(nav_error<=.0051,view+" navigation follows turn in same render frame")
   check(threat_error<=.00001,view+" incoming direction follows turn in same render frame")
   check(absf(wrapf(nav.arrow.rotation-nav.bearing,-PI,PI))<.00001,"arrow is real transform")
   await process_frame
 check(game.hud._frame.get_instance_id()==frame_id and nav.get_instance_id()==nav_id and nav.arrow.get_instance_id()==arrow_id,"no layout or control rebuild")
 check(game.hud._hud.sector.text==old_caption,"no full HUD text update on render frame")
 check(nav_draws==0 and arrow_draws<=5,"no compass redraw on turns except alignment-color transitions")
 print("DIRECTION_WITNESS max_nav_rad=",max_waypoint_error," max_threat_rad=",max_reticle_error," nav_draws=",nav_draws," arrow_draws=",arrow_draws)
 # Continuous movement changes bearing with a still-valid target.
 var start:Vector3=game.player.global_position
 game.player.touch_move=Vector2(1,0);await ticks(25);game.player.touch_move=Vector2.ZERO
 game._process(1./60)
 check(game.player.global_position.distance_to(start)>.2,"actual player motion")
 check(absf(wrapf(nav.bearing-actual_bearing(),-PI,PI))<=.0051,"bearing follows movement too")
 # Screen transition must not resurrect stale directional widgets.
 game._action("pause");await ticks(2)
 check(game.state=="pause" and game.hud.screen=="pause","pause discards game controls")
 game._action("resume");await ticks(2)
 check(game.state=="play" and game.hud.screen=="game","resume rebuilds valid game HUD")
 game._refresh_hud()
 check(absf(wrapf(game.hud._hud.nav.bearing-actual_bearing(),-PI,PI))<=.0051,"resume restores current bearing")
 game._menu();await ticks(2)
 check(game._direction_waypoint==null and game.state=="menu","no cached waypoint after world release")
 game.queue_free();await process_frame;OS.delay_msec(350);await process_frame
 print("DIRECTIONAL_FRAME_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)
