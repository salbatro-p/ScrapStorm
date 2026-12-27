extends Node
## Actual engine screenshots of the live cinematic in the production Main.
## Pauses only the frame clock in this fixture to hold authored camera samples.
const Main=preload("res://main.tscn")
var game
var busy:=false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game.campaign.save_at();game.campaign.save_settings()
 select(0)
func select(id:int)->void:
 if busy:return
 busy=true
 if is_instance_valid(game.cinematic_camera):game.hud.action.emit("cinematic_skip",null)
 if game.state=="play":game.hud.action.emit("menu",null)
 var sector:=id if id<8 else 7
 game.campaign.language="ar" if id==8 else "en"
 game.campaign.camera_mode="tpp" if id==9 else "fpp"
 game.campaign.save_settings();game.hud.set_language(game.campaign.language)
 game.hud.action.emit("continue",null);game.hud.action.emit("expeditions_menu",null)
 game.hud.action.emit("expedition_begin",sector)
 for i in range(900):
  if game.state=="cinematic":break
  await get_tree().process_frame
 if game.state!="cinematic":push_error("Missing actual cinematic");busy=false;return
 game.set_process(false)
 game.cinematic_elapsed=game.cinematic_duration*(.30 if id<9 else .85);game._tick_cinematic(0)
 for i in range(6):await RenderingServer.frame_post_draw
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"sector":sector,"state":game.state,"title":game.hud._cinematic_title,"caption":game.hud._cinematic_caption,"pose":str(game.cinematic_camera.global_position),"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:select(e.physical_keycode-KEY_0)
