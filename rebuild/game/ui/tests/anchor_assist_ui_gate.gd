extends "res://ui/tests/ui_gate.gd"
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]);_fixture_accept_preference(n,v));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  vp.size=size;await process_frame
  for lang in ["en","ar"]:
   for mobile in [true,false]:
    ui.set_touch_controls(mobile);ui.set_language(lang)
    var tag:=str(size)+"/"+str(lang)+"/"+str(mobile)
    ui.show_settings();ui._dispatch("settings_comfort",null);await process_frame
    _check_layout(tag+"/precise",mobile)
    var precise:=_find_button("anchor_assist",false,true);var assist:=_find_button("anchor_assist",true,true)
    check(precise!=null and assist!=null,tag+" two distinct timing preferences")
    if precise==null or assist==null:continue
    check(not _actual_rect(precise).intersects(_actual_rect(assist)),tag+" timing targets do not overlap")
    action_log.clear();await _tap("anchor_assist",true,true)
    check(ui.anchor_assist and action_log==[["anchor_assist",true]],tag+" real assisted selector event")
    _check_layout(tag+"/assisted",mobile)
    action_log.clear();await _tap("anchor_assist",false,true)
    check(not ui.anchor_assist and action_log==[["anchor_assist",false]],tag+" real precise selector event")
    action_log.clear();ui.set_runtime_preferences({"anchor_assist":true})
    check(ui.anchor_assist and action_log.is_empty(),tag+" restore preference without event")
    ui.show_game();var sample:=_sample(lang)
    sample.unlocks={"thread":true,"inertia":true,"slow":true,"meteor":true}
    sample.lamp_available=false;sample.inertia_pending=6.2;sample.cooldowns={"inertia":0.0};sample.cooldown_max={"inertia":.9}
    ui.update_hud(sample);await process_frame
    check(_find_button("inertia")!=null and not _find_button("inertia").disabled,tag+" armed action remains cancellable")
    var label:Label=ui._abilities.inertia.status
    check(label.text.contains("CANCEL" if lang=="en" else "إلغاء"),tag+" real armed/cancel caption")
    _check_layout(tag+"/armed",mobile)
    action_log.clear();await _tap("inertia")
    check(action_log==[["inertia",null]],tag+" actual cancellation button emits once")
    ui.update_hud({"inertia_pending":0.0,"cooldowns":{"inertia":.4},"cooldown_max":{"inertia":.9}});await process_frame
    check(_find_button("inertia").disabled and not label.text.contains("CANCEL" if lang=="en" else "إلغاء"),tag+" normal cooldown restored")
 print("ANCHOR_ASSIST_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
