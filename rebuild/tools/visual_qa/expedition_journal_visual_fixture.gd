extends Node
const Main=preload("res://main.tscn")
var game
var busy:=false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.restore({"version":1,"chapter":0,"upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game.campaign.save_at();game._menu()
 select(0)
func select(id:int)->void:
 if busy:return
 busy=true
 match id:
  0:
   game.hud.show_challenge();game.hud.action.emit("expeditions_menu",null)
  1:
   game.hud.action.emit("expeditions_back",null)
   game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","field_records":{"meridian_revision":true,"meridian_blank":true},"echoes":{"7:signal":true},"upgrades":{},"has_checkpoint":true,"graphics":"performance"})
   game.campaign.save_at();game.hud.action.emit("continue",null);game.hud.action.emit("expeditions_menu",null)
  2:
   game.hud.action.emit("expeditions_back",null)
   game.campaign.language="ar";game.campaign.save_settings();game._refresh_live_language();game.hud.set_language("ar");game.hud.action.emit("continue",null);game.hud.action.emit("expeditions_menu",null)
  3:
   game.hud.action.emit("expedition_begin",7)
   for i in range(900):
    if game.state=="cinematic":break
    await get_tree().process_frame
   if game.state=="cinematic":game.hud.action.emit("cinematic_skip",null)
  4:
   game.hud.action.emit("menu",null)
 for i in range(10):await RenderingServer.frame_post_draw
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"screen":str(game.hud.screen),"state":game.state,"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_4:select(e.physical_keycode-KEY_0)
