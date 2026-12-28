extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Receiver=preload("res://world/orison_receivers.gd")
var game:Node
var n:=0;var fails:Array[String]=[];var distance:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",label);if not ok:fails.append(label)
func ticks(count:int)->void:
 for i in count:
  var before:Vector3=game.player.global_position if is_instance_valid(game.player) else Vector3.ZERO
  await physics_frame
  if is_instance_valid(game.player):distance+=before.distance_to(game.player.global_position)
func walk(at:Vector3,limit:=480)->bool:
 for i in limit:
  var p:Vector3=game.player.global_position;var d:=Vector3(at.x-p.x,0,at.z-p.z)
  if d.length()<.22:game.player.touch_move=Vector2.ZERO;await ticks(14);return true
  var l:Vector3=game.player.global_basis.inverse()*d.limit_length(1);game.player.touch_move=Vector2(l.x,l.z);await ticks(1)
 game.player.touch_move=Vector2.ZERO;return false
func route(points:Array)->bool:
 for p in points:
  if not await walk(p):return false
 return true
func run()->void:
 game=Main.instantiate();root.add_child(game);await process_frame
 var data:Dictionary=game.campaign.snapshot();data.chapter=20;data.ending="awaken";data.afterlight_decision="transmit";data.harbor_decision="blueprints";data.meridian_decision="broadcast";data.cinder_decision="cadence";data.foundry_decision="keep_templates";data.has_checkpoint=true;data.camera="fpp";data.language="en"
 check(game.campaign.restore(data),"isolated chapter21 fixture");game._start_chapter()
 for i in 100:
  if game.state=="chapter":break
  await process_frame
 game.hud.action.emit("chapter_begin",null);await ticks(20)
 var r:Dictionary=Receiver.ROOMS[0]
 var energy:float=game.player.energy
 game.hud.action.emit("counterpart",null);await ticks(4)
 check(game.counterpart.state=="idle" and game.player.energy==energy,"lobby rejects recording without charge")
 check(await walk(r.start),"actual walk into receiver region")
 game.hud.action.emit("counterpart",null);await ticks(3)
 check(game.counterpart.state=="recording","actual trace initiated")
 await ticks(25);var t:=float(game.counterpart.elapsed);var count:=int(game.counterpart.points.size())
 game.hud.action.emit("pause",null);await ticks(80)
 check(game.counterpart.elapsed==t and game.counterpart.points.size()==count,"pause freezes actual recording")
 game.hud.action.emit("counterpart",null)
 check(not game.counterpart.requested,"paused HUD input cannot queue recording action")
 game.hud.action.emit("resume",null);await ticks(4)
 check(game.counterpart.state=="recording","normal recording resumes")
 check(await walk(r.a),"real walk to cyan")
 for i in 380:
  if game.counterpart.state=="ready":break
  await ticks(1)
 check(game.counterpart.state=="ready","ready trace persists")
 game.hud.action.emit("counterpart",null);await ticks(8)
 check(game.counterpart.state=="playing","normal replay")
 var replay:=float(game.counterpart.play_time);var ghost_pos:Vector3=game.counterpart_visual.global_position
 game.hud.action.emit("pause",null);await ticks(80)
 check(game.counterpart.play_time==replay and game.counterpart_visual.global_position==ghost_pos and game.counterpart_visual.animation.speed_scale==0,"pause freezes live replay and animation")
 game.counterpart.rejected.connect(func(reason:String):print("PAUSE_REJECT ",reason));game.hud.action.emit("resume",null);await ticks(3)
 print("PAUSE_OBS ",game.counterpart.state," time=",game.counterpart.play_time," before=",replay," anim=",game.counterpart_visual.animation.speed_scale," floor=",game.player.is_on_floor()," actor=",game.player.global_position," ghost=",game.counterpart_visual.global_position)
 check(game.counterpart.play_time>replay and game.counterpart_visual.animation.speed_scale>0,"resume restores actual replay")
 check(await walk(r.b),"actual second actor location")
 var sys=game.world.orison_system
 for i in 380:
  if sys.opened[0]:break
  await ticks(1)
 check(sys.opened[0] and not sys.door_shapes[0].disabled and game.campaign.progress==0,"door is currently animating and collision remains")
 var door_y:float=sys.door_visuals[0].position.y
 game.hud.action.emit("pause",null);await ticks(100)
 check(not sys.door_shapes[0].disabled and absf(sys.door_visuals[0].position.y-door_y)<.015 and game.campaign.progress==0,"pause freezes door lift and grants no progress")
 game.hud.action.emit("resume",null);await ticks(95)
 check(sys.door_shapes[0].disabled and sys.door_visuals[0].position.y>=4.45,"door resumes and removes collider only when open")
 check(await walk(Vector3(0,.015,6.6)) and await walk(Vector3(0,.015,4.0)) and game.campaign.progress==1,"normal crossing grants exactly one progress")
 game.hud.action.emit("menu",null);await ticks(8)
 print("ORISON_PAUSE_RUNTIME ",n-fails.size(),"/",n," meters=",distance," failures=",JSON.stringify(fails));await create_timer(.25).timeout;game.queue_free();game=null;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
