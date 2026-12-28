extends Node
const Game=preload("res://main.tscn")
var game:Node
var busy:=false
var saw_warm_status:=false
func _ready()->void:
 game=Game.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.graphics="performance";game.hud.set_runtime_preferences(game.campaign.runtime_preferences());print("WARM_RUNTIME_BOOT ",RenderingServer.get_current_rendering_method()," web=",OS.has_feature("web"))
func _input(e:InputEvent)->void:
 if busy or not e is InputEventKey or not e.pressed or e.echo:return
 if e.physical_keycode in [KEY_F1,KEY_F2]:busy=true;run(e.physical_keycode==KEY_F2)
func wait_state(states:Array,limit:int=1800)->bool:
 for i in limit:
  if game.hud.screen=="loading" and game.hud._loading_warming and not saw_warm_status:
   saw_warm_status=true;print("WARM_RUNTIME_STAGE")
  if game.state in states:return true
  await get_tree().process_frame
 return false
func cast(kind:String)->Dictionary:
 var before:float=game.player.energy;var start:=Time.get_ticks_usec()
 game.hud.action.emit(kind,null)
 var cpu:=float(Time.get_ticks_usec()-start)/1000.0
 await RenderingServer.frame_post_draw
 var first:=float(Time.get_ticks_usec()-start)/1000.0
 var t:=Time.get_ticks_usec();await RenderingServer.frame_post_draw
 return {"kind":kind,"cpu_ms":cpu,"first_ms":first,"next_ms":float(Time.get_ticks_usec()-t)/1000.0,"charge":before-game.player.energy,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}
func run(warm:bool)->void:
 # QA control bypasses only the prewarm, keeping exact Performance settings,
 # actual loading, world and effects identical. No production preference.
 game.vfx_warmup.diagnostic_enabled=warm
 if not warm:game.vfx_warmup.prepared=true
 var start:=Time.get_ticks_usec()
 game.hud.action.emit("new_game",null)
 if not await wait_state(["cinematic","chapter"]):print("WARM_RUNTIME_FAIL load");return
 var load_ms:=float(Time.get_ticks_usec()-start)/1000.0
 if game.state=="cinematic":game.hud.action.emit("cinematic_skip",null)
 if not await wait_state(["chapter"]):print("WARM_RUNTIME_FAIL briefing");return
 var clean:bool=game.campaign.progress==0 and game.player.energy==game.player.max_energy and game.player.health==game.player.max_health and game.get_node_or_null("TransientVfxWarmup")==null
 game.hud.action.emit("chapter_begin",null)
 for i in 6:await RenderingServer.frame_post_draw
 var casts:Array=[]
 for id in ["attack","pulse","shield"]:
  casts.append(await cast(id));await RenderingServer.frame_post_draw
 await get_tree().create_timer(.48).timeout;casts.append(await cast("attack"))
 # Actual second load, same production code path, no duplicate preparation.
 var before:Dictionary=game.vfx_warmup.last_report.duplicate()
 saw_warm_status=false;game._start_chapter(false);await wait_state(["chapter"])
 var repeated:bool=game.vfx_warmup.last_report==before and not saw_warm_status and game.get_node_or_null("TransientVfxWarmup")==null
 print("WARM_RUNTIME_RESULT ",JSON.stringify({"warm":warm,"load_ms":load_ms,"warm_report":before,"clean_gameplay_before_cast":clean,"no_repeat":repeated,"casts":casts,"profile":game.campaign.graphics}))
