extends Node
## Diagnostic-only fixture. Never included in playable source. This uses the real
## main scene and HUD, no gameplay acceptance; isolate rendering contribution.
const Main=preload("res://main.tscn")
var game
var busy:=false
var enemies:Array[Node3D]=[]
var player_visual:Node3D
var hud_canvas:CanvasLayer
var world_visual:Node3D
var fixture_pos:=Vector3(0,.15,49)
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func wait_state(value:String)->bool:
 for i in range(1200):
  if game.state==value:return true
  await get_tree().process_frame
 return false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);game.hud.action.emit("cinder_begin",null)
 if not await wait_state("cinematic"):push_error("diagnostic arrival failed");return
 game.hud.action.emit("cinematic_skip",null);game.hud.action.emit("chapter_begin",null)
 if not await wait_state("play"):push_error("diagnostic gameplay entry failed");return
 for e in get_tree().get_nodes_in_group("enemy"):
  if not game.live.is_ancestor_of(e):continue
  var m:Node3D=e.get_node_or_null("ActorVisual")
  if m!=null:enemies.append(m)
  e.set_physics_process(false)
 game.player.set_physics_process(false)
 game.world.inertia_system.set_physics_process(false)
 game.set_physics_process(false)
 hud_canvas=game.hud
 world_visual=game.world._visuals
 print("ATTRIBUTION_READY ",JSON.stringify({"enemies":enemies.size(),"sector":game.campaign.chapter,"state":game.state,"scale":get_viewport().scaling_3d_scale}))
 await select(0)
func pct(rows:Array[float],p:float)->float:
 return rows[clampi(ceili(rows.size()*p)-1,0,rows.size()-1)]
func select(id:int)->void:
 if busy:return
 busy=true
 var tpp:=id>=5
 var mode:=id%5
 game.player.set_perspective("tpp" if tpp else "fpp")
 # Physics frozen to reduce variance, but camera transition needs manual ticks.
 for i in range(45):
  game.player._update_camera(1.0/60.0)
  await get_tree().process_frame
 # Reuse the exact pre-existing visibility established by camera mode. Only
 # a single diagnostic category hidden at a time, then restore before next.
 for e in enemies:e.visible=true
 world_visual.visible=true
 hud_canvas.visible=true
 var gear:Node3D=game.player.avatar if tpp else game.player.first_person_gear
 player_visual=gear
 if gear!=null:gear.visible=true
 if mode==1:hud_canvas.visible=false
 if mode==2:
  for e in enemies:e.visible=false
 if mode==3 and gear!=null:gear.visible=false
 if mode==4:world_visual.visible=false
 await frames(16)
 var elapsed:Array[float]=[];var prev:=Time.get_ticks_usec()
 for i in range(40):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();elapsed.append((now-prev)/1000.0);prev=now
 elapsed.sort()
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"diagnostic":mode,"view":game.player.camera_mode,"p50_ms":pct(elapsed,.5),"p95_ms":pct(elapsed,.95),"p99_ms":pct(elapsed,.99),"max_ms":elapsed.back(),"over100":elapsed.filter(func(x):return x>100.0).size(),"samples":elapsed.size(),"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),"engine_state":game.state}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:select(e.physical_keycode-KEY_0)
