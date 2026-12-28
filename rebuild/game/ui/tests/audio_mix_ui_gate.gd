extends "res://ui/tests/ui_gate.gd"
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]);_fixture_accept_preference(n,v));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang:String in ["en","ar"]:
   vp.size=size;await process_frame;ui.set_language(lang);ui.set_touch_controls(true);ui.show_settings();await process_frame
   var tag:="%s/%s"%[size,lang]
   for page in ["settings_general","settings_display","settings_comfort","settings_audio"]:
    action_log.clear();await _tap(page);check(action_log.is_empty(),tag+" navigation action stays internal "+page)
    _check_layout(tag+"/"+page)
   for field in ["volume","sfx_volume","ambience_volume","cue_volume"]:
    for value in [0,50,100]:
     action_log.clear();await _tap(field,value,true)
     check(action_log==[[field,value]],tag+" real touch route "+field+" "+str(value))
     var property:="master_volume" if field=="volume" else str(field)
     check(ui.get(property)==value,tag+" actual selected level "+field)
   action_log.clear();ui.set_runtime_preferences({"volume":50,"sfx_volume":0,"ambience_volume":50,"cue_volume":100});await process_frame
   check(action_log.is_empty() and ui.master_volume==50 and ui.sfx_volume==0 and ui.ambience_volume==50 and ui.cue_volume==100,tag+" restoring is silent and exact")
   _check_layout(tag+"/restored")
 print("AUDIO_MIX_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
