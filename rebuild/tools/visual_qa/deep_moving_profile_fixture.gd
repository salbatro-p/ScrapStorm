extends Node
## Controlled actual Main + normal player input. Hostile movement is disabled
## only in this cost-isolation fixture; no gameplay or Android FPS claim.
const Main=preload("res://main.tscn")
var game
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance","camera":"fpp"})
 game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);game.hud.action.emit("expeditions_menu",null);game.hud.action.emit("expedition_begin",3)
 for i in range(1200):
  if game.state=="cinematic":break
  await get_tree().process_frame
 if game.state!="cinematic":push_error("fixture failed to load sector");return
 game.hud.action.emit("cinematic_skip",null)
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 await frames(10)
 await walk(0,false)
 await walk(1,true)
func percentile(a:Array[float],v:float)->float:
 return a[clampi(ceili(a.size()*v)-1,0,a.size()-1)]
func walk(id:int,back:bool)->void:
 if back:
  game.hud.action.emit("camera","tpp")
  await frames(8)
 var start:Vector3=game.player.global_position
 var dest:=start.z+(18.0 if back else -18.0)
 var elapsed:Array[float]=[]
 var triangles:Array[float]=[];var draws:Array[float]=[]
 var prev:=Time.get_ticks_usec();var meters:=0.0;var pos:=start
 game.player.touch_move=Vector2(0,1 if back else -1)
 for i in range(900):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();elapsed.append((now-prev)/1000.0);prev=now
  triangles.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME));draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  var current:Vector3=game.player.global_position;meters+=current.distance_to(pos);pos=current
  if (back and current.z>=dest) or (not back and current.z<=dest):break
  if game.state!="play":break
 game.player.touch_move=Vector2.ZERO
 elapsed.sort();triangles.sort();draws.sort()
 var ok:bool=absf(pos.z-start.z)>=17.9 and game.state=="play"
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"mode":"tpp" if back else "fpp","walk_m":meters,"z_displacement":pos.z-start.z,"ok":ok,"samples":elapsed.size(),"p50_ms":percentile(elapsed,.5),"p95_ms":percentile(elapsed,.95),"p99_ms":percentile(elapsed,.99),"max_ms":elapsed.back(),"over100":elapsed.filter(func(v):return v>100.0).size(),"draws_p95":percentile(draws,.95),"primitives_p95":percentile(triangles,.95),"VRAM":int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))}))
