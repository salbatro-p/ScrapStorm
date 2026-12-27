extends Node
## Controlled actual Main+player input, same runtime source for A and E
## except World art. Two warmup traversals then six measured legs per camera.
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
 await benchmark(0,"fpp")
 game.hud.action.emit("camera","tpp");await frames(12)
 await benchmark(1,"tpp")
func pct(rows:Array[float],v:float)->float:return rows[clampi(ceili(rows.size()*v)-1,0,rows.size()-1)]
func leg(dest:float,elapsed:Array[float],triangles:Array[float],draws:Array[float],record:bool)->Dictionary:
 var start:Vector3=game.player.global_position;var forward:=dest<start.z
 var prev:=Time.get_ticks_usec();var pos:=start;var distance:=0.0
 game.player.touch_move=Vector2(0,-1 if forward else 1)
 for i in range(900):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();var current:Vector3=game.player.global_position
  if record:
   elapsed.append((now-prev)/1000.0)
   triangles.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME));draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  prev=now;distance+=current.distance_to(pos);pos=current
  if (forward and pos.z<=dest) or (not forward and pos.z>=dest):break
  if game.state!="play":break
 game.player.touch_move=Vector2.ZERO
 return {"ok":absf(pos.z-dest)<1.0 and game.state=="play","distance":distance}
func benchmark(id:int,mode:String)->void:
 var elapsed:Array[float]=[];var triangles:Array[float]=[];var draws:Array[float]=[]
 for dest in [14.0,32.0]:
  var warm:=await leg(dest,elapsed,triangles,draws,false)
  if not warm.ok:push_error("warmup path blocked");return
 var good:=0;var meters:=0.0
 for dest in [14.0,32.0,14.0,32.0,14.0,32.0]:
  var result:=await leg(dest,elapsed,triangles,draws,true);meters+=float(result.distance)
  if result.ok:good+=1
 elapsed.sort();triangles.sort();draws.sort()
 if elapsed.is_empty():push_error("no frame samples");return
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"mode":mode,"ok":good==6 and meters>105.0,"legs":good,"walk_m":meters,"samples":elapsed.size(),"p50_ms":pct(elapsed,.5),"p95_ms":pct(elapsed,.95),"p99_ms":pct(elapsed,.99),"max_ms":elapsed.back(),"over100":elapsed.filter(func(v):return v>100.0).size(),"draws_p95":pct(draws,.95),"primitives_p95":pct(triangles,.95),"VRAM":int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))}))
