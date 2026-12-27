extends "res://ui/tests/ui_gate.gd"
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   vp.size=size;await process_frame;ui.set_touch_controls(true);ui.set_language(lang)
   var tag:=str(size)+"/"+str(lang)
   var unlocked:Array[int]=[0,2]
   ui.show_expeditions(unlocked,{0:{"recovered":1,"total":2},2:{"recovered":3,"total":3},7:{"recovered":3,"total":3}});await process_frame
   _check_layout(tag)
   for sector in range(8):
    var b:=_find_button("expedition_begin",sector,true)
    var content:=[]
    for child:Control in _controls(b):
     if child is Label:content.append(child.text)
    var footer:=("1/2  RECOVERED" if lang=="en" else "استُعيد  1/2") if sector==0 else (("3/3  RECOVERED" if lang=="en" else "استُعيد  3/3") if sector==2 else ("STORY LOCKED" if lang=="en" else "مغلق بالقصة"))
    check(content.has(footer),tag+" actual footer "+str(sector))
    if not unlocked.has(sector):
     check(not b.accessibility_name.contains("3/3") and not b.accessibility_name.contains("recovered"),tag+" no locked archive information")
    action_log.clear();await _tap("expedition_begin",sector,true)
    check(action_log==([["expedition_begin",sector]] if unlocked.has(sector) else []),tag+" real card action")
 print("EXPEDITION_JOURNAL_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
