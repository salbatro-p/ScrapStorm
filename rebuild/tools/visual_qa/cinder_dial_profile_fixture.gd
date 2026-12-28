extends Node
## Independent static UI diagnostic, not a playthrough. Both versions load
## identical Main scene; modify only display telemetry for specific dial states.
const Main=preload("res://main.tscn")
var game
var busy:=false
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func wait_state(value:String)->bool:
 for i in range(1200):
  if game.state==value:return true
  await get_tree().process_frame
 return false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.hud.set_language("en")
 game.hud.show_menu(false)
 await select(0)
func pct(rows:Array[float],p:float)->float:
 return rows[clampi(ceili(rows.size()*p)-1,0,rows.size()-1)]
func enter_game()->bool:
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{"armor":3,"battery":3,"cannon":2,"chronometer":1,"conductor":1,"shield":3},"has_checkpoint":true,"graphics":"performance"})
 game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);game.hud.action.emit("cinder_begin",null)
 if not await wait_state("cinematic"):return false
 game.hud.action.emit("cinematic_skip",null);game.hud.action.emit("chapter_begin",null)
 if not await wait_state("play"):return false
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 game.player.set_physics_process(false);game.world.inertia_system.set_physics_process(false);game.set_physics_process(false)
 return true
func select(id:int)->void:
 if busy:return
 busy=true
 if id==1:game.hud.set_language("ar");game.hud.show_menu(false)
 if id==2:
  game.hud.set_language("en");game.hud.show_menu(true)
  if not await enter_game():push_error("actual UI diagnostic Cinder entry failed");return
 if id>=2:
  var lang:="ar" if id>=5 else "en"
  game.hud.set_language(lang)
  var amount:float=[0.0,.5,.98][(id-2)%3]
  var cds:Dictionary={}
  for key in game.hud._abilities:cds[key]={"remaining":amount*5.0,"max":5.0}
  game.hud.update_hud({"cooldowns":cds,"cooldown_max":{}})
  if id>=5 and id==5:
   game.player.set_perspective("tpp")
   for j in range(45):
    game.player._update_camera(1.0/60.0)
    await get_tree().process_frame
  var sizes:Array=[]
  for detail in game.hud._abilities.values():
   var d=detail.dial
   sizes.append({"width":d.size.x,"height":d.size.y,"compact":d.compact_render,"amount":d.amount,"disabled":detail.button.disabled})
  print("DIAL_REAL_WITNESS ",id," ",JSON.stringify(sizes))
 await frames(12)
 var rows:Array[float]=[];var prev:=Time.get_ticks_usec()
 for i in range(48):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();rows.append((now-prev)/1000.0);prev=now
 rows.sort()
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"screen":game.hud.screen,"view":game.player.camera_mode if is_instance_valid(game.player) else "menu","p50_ms":pct(rows,.5),"p95_ms":pct(rows,.95),"p99_ms":pct(rows,.99),"max_ms":rows.back(),"samples":rows.size(),"over100":rows.filter(func(x):return x>100.0).size(),"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_7:select(e.physical_keycode-KEY_0)
