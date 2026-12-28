extends SceneTree
const Main=preload("res://main.tscn")
var g
func _initialize()->void:call_deferred("run")
func ticks(k:int)->void:
 for i in k:await process_frame
func run()->void:
 g=Main.instantiate();root.add_child(g);await ticks(8);g._action("new_game");await ticks(8)
 if g.state=="cinematic":g._action("cinematic_skip");await ticks(8)
 if g.state=="chapter":g._action("chapter_begin")
 await ticks(20)
 for foe in get_nodes_in_group("enemy"):foe.queue_free()
 await process_frame
 g._refresh_hud()
 var target:Node3D=g._navigation_target()
 var n:Control=g.hud._hud.nav;var r:Control=g.hud._hud.crosshair
 var dir:float=g.player.yaw+.8
 g.hud.confirm_incoming(dir,g.player.yaw,false)
 var rows:Array=[]
 for i in range(32):
  # Same real look method and default HUD physics cadence; manually invoke
  # render presentation after input to evaluate the first available frame.
  g.player.look(Vector2(36 if i<16 else -36,0))
  g._process(1.0/60)
  var offset:Vector3=g.player.global_basis.inverse()*(target.global_position-g.player.global_position)
  var expected:=atan2(offset.x,-offset.z)
  rows.append({"i":i,"nav_error_deg":rad_to_deg(absf(wrapf(n.bearing-expected,-PI,PI))),"reticle_error_deg":rad_to_deg(absf(wrapf(r.facing_yaw-g.player.yaw,-PI,PI)))})
  await process_frame
 var start:=Time.get_ticks_usec()
 for i in range(10000):g._process(1.0/60)
 var cost:=float(Time.get_ticks_usec()-start)/10000.0
 print("DIRECTION_LATENCY ",JSON.stringify({"samples":rows,"stationary_render_update_us":cost}))
 g.queue_free();await process_frame;OS.delay_msec(350);await process_frame;quit()
