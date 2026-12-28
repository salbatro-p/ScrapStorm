extends Node3D
const Old=preload("res://fixtures/hud_before_dial_trial.gd")
const New=preload("res://ui/hud.gd")
var hud:Node
var stage:=0
var busy:=false
var draws:=0
var target_dial:Control
func _ready()->void:
 var bg:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#1d2934");bg.environment=e;add_child(bg)
 var c:=Camera3D.new();add_child(c);c.current=true
 print("HUD_DIAL_BOOT")
func _input(e:InputEvent)->void:
 if busy or not e is InputEventKey or not e.pressed or e.echo:return
 if e.physical_keycode==KEY_F1:busy=true;sample()
func sample()->void:
 if stage>=16:busy=false;return
 if is_instance_valid(hud):remove_child(hud);hud.queue_free()
 var choice:=stage%2==1
 var power: String=["thread","inertia","foldframe","counterpart"][int(stage/4)]
 var lang: String=["en","ar"][int(stage/2)%2]
 hud=New.new() if choice else Old.new();add_child(hud);await get_tree().process_frame
 hud.set_language(lang);hud.set_touch_controls(true);hud.show_game()
 var unlocks:Dictionary={"thread":true,"slow":true,"meteor":true}
 unlocks[power]=true
 var chapter:int={"thread":11,"inertia":17,"foldframe":19,"counterpart":21}[power]
 var d:Dictionary={"chapter":chapter,"chapter_title":"Signal","objective":"Recover the trace","objective_done":2,"objective_total":3,"unlocks":unlocks,"hp":57.0,"energy":42.0,"counterpart_state":"playing" if power=="counterpart" else "idle","counterpart_inside":true,"counterpart_progress":.55,"thread_progress":.55 if power=="thread" else 0.0,"inertia_pending":3.96 if power=="inertia" else 0.0,"foldframe_transition":power=="foldframe","foldframe_remaining":.154,"cooldowns":{},"cooldown_max":{}}
 hud.update_hud(d);await get_tree().process_frame
 if not hud._abilities.has(power):print("HUD_DIAL_FIXTURE_ERROR missing ",power);busy=false;return
 target_dial=hud._abilities[power].dial
 target_dial.draw.connect(func():draws+=1)
 for i in 4:await RenderingServer.frame_post_draw
 draws=0
 var samples:Array[float]=[]
 for i in 30:
  var start:=Time.get_ticks_usec();hud.update_hud(d);samples.append(float(Time.get_ticks_usec()-start))
  await RenderingServer.frame_post_draw
 samples.sort()
 print("HUD_DIAL_FRAME ",JSON.stringify({"id":stage,"power":power,"lang":lang,"optimized":choice,"draw_callbacks":draws,"updates":30,"amount":target_dial.amount,"status":hud._abilities[power].status.text,"p50_update_us":samples[15]}))
 stage+=1;busy=false
