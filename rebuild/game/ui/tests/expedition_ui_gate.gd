extends "res://ui/tests/ui_gate.gd"
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   vp.size=size;await process_frame;ui.set_touch_controls(true);ui.set_language(lang)
   var tag:=str(size)+"/"+str(lang)
   ui.show_menu(false);ui.show_challenge();await process_frame
   check(_find_button("expeditions_menu")==null,tag+" no replay without checkpoint")
   ui.show_menu(true);ui.show_challenge();await process_frame
   _check_layout(tag+"/challenge")
   action_log.clear();await _tap("expeditions_menu");check(action_log==[["expeditions_menu",null]],tag+" real challenge entrance")
   for unlocked:Array[int] in [Array([0,2],TYPE_INT,"",null),Array([0,1,2,3,4,5,6,7],TYPE_INT,"",null)]:
    ui.show_expeditions(unlocked);await process_frame
    _check_layout(tag+"/replay-"+str(unlocked.size()))
    for sector in range(8):
     var b:=_find_button("expedition_begin",sector,true)
     check(b!=null,tag+" actual unique card "+str(sector))
     if b==null:continue
     check(b.disabled!=unlocked.has(sector),tag+" lock state agrees with checkpoint "+str(sector))
     var preview_count:=0
     for c:Control in _controls(b):
      if c is TextureRect and c.texture!=null and c.texture.resource_path.begins_with("res://assets/ui/expeditions/"):
       preview_count+=1
       check(c.texture.resource_path.ends_with("sector_%02d.jpg"%(sector+1)),tag+" actual sector preview")
      if c is Label:
       check(_actual_rect(b).grow(1).encloses(_actual_rect(c)),tag+" card text inside "+c.text)
       if not unlocked.has(sector):check(not c.text in Hud.CampaignCatalog.SECTORS and not c.text in Hud.CampaignCatalog.SECTORS_AR,tag+" no locked story spoiler")
     check(preview_count==(1 if unlocked.has(sector) else 0),tag+" only unlocked sector reveals artwork")
     action_log.clear();await _tap("expedition_begin",sector,true)
     check(action_log==([["expedition_begin",sector]] if unlocked.has(sector) else []),tag+" real touch action respects lock "+str(sector))
    action_log.clear();await _tap("expeditions_back");check(action_log==[["expeditions_back",null]],tag+" actual return action")
   ui.show_meridian_review("Choice preserved.");await process_frame
   _check_layout(tag+"/postgame")
   action_log.clear();await _tap("expeditions_menu");check(action_log==[["expeditions_menu",null]],tag+" real postgame entrance")
 print("EXPEDITION_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
