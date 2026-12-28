extends "res://ui/tests/ui_gate.gd"
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   vp.size=size;await process_frame;ui.set_touch_controls(true);ui.set_language(lang)
   var tag:=str(size)+"/"+str(lang)
   ui.show_meridian_review("The Meridian decision is preserved.");await process_frame;_check_layout(tag+"/arc-offer")
   action_log.clear();await _tap("cinder_begin");check(action_log==[["cinder_begin",null]],tag+" actual new arc offer input")
   ui.show_cinder_choice("يمكن لجدول المحرك أن يشمل المنتظرين. اختر الإيقاع الموزع أو احتياطي الحركة." if lang=="ar" else "The engine's schedule can finally include those who wait. Share its time, or reserve a longer hold.");await process_frame
   _check_layout(tag+"/choice")
   var titles:Array[Control]=[];var rewards:Array[Control]=[]
   for c:Control in _controls(ui._frame):
    if c is Label:
     if c.text in ["DISTRIBUTED CADENCE","MOTION RESERVE","إيقاع موزّع","احتياطي الحركة"]:titles.append(c)
     if c.text.begins_with("Anchor costs") or c.text.begins_with("+3 seconds") or c.text.begins_with("تكلفة المرساة") or c.text.begins_with("ثلاث ثوان"):rewards.append(c)
   check(titles.size()==2 and rewards.size()==2,tag+" exact localized choice and reward labels")
   for t in titles:
    for r in rewards:check(not _actual_rect(t).intersects(_actual_rect(r)),tag+" separated title/reward text")
    for b in ui._buttons:
     if b.get_meta("action_name","")=="cinder_decision":check(not _actual_rect(t).intersects(_actual_rect(b)),tag+" choice title separated from buttons")
   for value in ["cadence","reserve_motion"]:
    action_log.clear();await _tap("cinder_decision",value,true);check(action_log==[["cinder_decision",value]],tag+" actual choice action "+value)
   ui.show_cinder_review("تم حفظ القرار." if lang=="ar" else "Your choice is preserved.");await process_frame;_check_layout(tag+"/review")
   action_log.clear();await _tap("expeditions_menu");check(action_log==[["expeditions_menu",null]],tag+" actual review expedition entrance")
   var ids:Array[int]=[0,1,2,3,4,5,6,7,8];var stats:Dictionary={}
   for i in ids:stats[i]={"recovered":i%4,"total":3}
   ui.show_expeditions(ids,stats);await process_frame;_check_layout(tag+"/nine-worlds")
   for i in ids:
    var b:=_find_button("expedition_begin",i,true)
    check(b!=null and not b.disabled,tag+" actual unlocked world "+str(i))
    var previews:=0
    for c:Control in _controls(b):
     if c is TextureRect and c.texture!=null and c.texture.resource_path.begins_with("res://assets/ui/expeditions/"):
      previews+=1
      check(c.texture.resource_path.ends_with("sector_%02d.jpg"%(i+1)),tag+" exact actual world artwork "+str(i))
    check(previews==1,tag+" exactly one rendered preview per unlocked world")
    action_log.clear();await _tap("expedition_begin",i,true);check(action_log==[["expedition_begin",i]],tag+" actual card input "+str(i))
   var locked_ids:Array[int]=[0,1,2,3,4,5,6,7]
   ui.show_expeditions(locked_ids,stats);await process_frame
   var locked:=_find_button("expedition_begin",8,true);check(locked!=null and locked.disabled,tag+" ninth world locked")
   for c:Control in _controls(locked):
    if c is TextureRect and c.texture!=null:check(not c.texture.resource_path.begins_with("res://assets/ui/expeditions/"),tag+" no locked art leak")
    if c is Label:check(not c.text in Hud.CampaignCatalog.SECTORS and not c.text in Hud.CampaignCatalog.SECTORS_AR,tag+" no locked name leak")
   action_log.clear();await _tap("expedition_begin",8,true);check(action_log.is_empty(),tag+" locked ninth card cannot open")
   ui.show_game();var sample:=_sample(lang)
   sample.unlocks={"thread":true,"inertia":true,"slow":true,"meteor":true}
   sample.lamp_available=false;sample.chapter=17;sample.chapter_title="عبء الحركة" if lang=="ar" else "The Burden of Motion"
   sample.objective="ثبّت السطحين المتحركين واعبر" if lang=="ar" else "Anchor both moving decks and cross"
   sample.cooldowns={"inertia":0.0};sample.cooldown_max={"inertia":.9}
   ui.update_hud(sample);await process_frame;_check_layout(tag+"/anchor")
   check(_find_button("inertia")!=null and _find_button("forge")==null and _find_button("prism")==null,tag+" single contextual new ability slot")
   check(ui._abilities.inertia.icon.texture!=null,tag+" original Anchor icon")
   action_log.clear();await _tap("inertia");check(action_log==[["inertia",null]],tag+" real Anchor touch input")
   ui.update_hud({"cooldowns":{"inertia":.4},"cooldown_max":{"inertia":.9}});await process_frame
   check(_find_button("inertia").disabled,tag+" active cooldown disables button")
 print("CINDER_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
