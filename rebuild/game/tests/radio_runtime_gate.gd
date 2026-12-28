extends SceneTree
const Main=preload("res://main.tscn")
const Records=preload("res://gameplay/field_record_catalog.gd")
var game;var checks:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in n:await physics_frame
func check(ok:bool,l:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l)
 if not ok:fails.append(l)
func run()->void:
 root.size=Vector2i(720,405);game=Main.instantiate();root.add_child(game);await ticks(7)
 game.campaign.restore({"version":1,"chapter":18,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game._start_chapter();await ticks(8);game.hud.action.emit("chapter_begin",null);await ticks(15)
 for e in get_nodes_in_group("enemy"):e.set_physics_process(false)
 var row:=Records.find("foundry_invalid_form");game._speak(row.title,row.ar,row.body,row.body_ar,8.0);await ticks(3)
 var total:float=game.radio_total
 check(total>8.0 and game.radio_time<=total and total>=float(row.body.length())/17.0+1.0-.01,"real reading duration extended for longest translation")
 check(game.hud._radio_pages.size()==2 and game.hud._radio_pages[0]==game.hud._hud.radio_line.text and game.hud._hud.radio_line.get_theme_font_size("font_size")==20,"first actual readable English page")
 var current:float=game.radio_time
 game.hud.action.emit("pause",null);await ticks(60)
 check(game.radio_time==current,"pause preserves actual reading clock")
 game.hud.action.emit("language","ar");await ticks(4)
 check(game.radio_line==row.body_ar and game.radio_total==total and game.radio_time==current,"live Arabic translation retains original duration and clock")
 game.hud.action.emit("resume",null);await ticks(8)
 check(" ".join(game.hud._radio_pages)==" ".join(String(row.body_ar).split(" ",false)) and game.hud._hud.radio_line.get_theme_font_size("font_size")==20,"actual Arabic full text paginated without shrink")
 game.hud.action.emit("pause",null);await ticks(3);game.hud.action.emit("language","en");await ticks(3);game.hud.action.emit("resume",null);await ticks(5)
 await ticks(ceili(total*.65*60.0))
 check(game.hud._hud.radio_line.text==game.hud._radio_pages[-1] and game.hud._hud.radio_page.text=="02/02","real elapsed time advances to second full-size page")
 await ticks(ceili(total*.55*60.0))
 check(game.radio_time<=0 and not game.hud._hud.radio_panel.visible,"finished caption disappears without stale overlay")
 print("RADIO_RUNTIME_GATE ",checks-fails.size(),"/",checks," duration=",total," failures=",JSON.stringify(fails))
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 for item in game.fx.audio_voices:
  if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout;game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
