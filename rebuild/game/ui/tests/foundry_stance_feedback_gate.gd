extends "res://ui/tests/ui_gate.gd"
## Current Arc VI gate; previous Cinder UI gate remains as historical and
## tests preceding content with its former catalog expectations separately.
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   vp.size=size;await process_frame;ui.set_touch_controls(true);ui.set_language(lang)
   var tag:=str(size)+"/"+str(lang)
   ui.show_cinder_review("تم حفظ القرار." if lang=="ar" else "The Cinder decision is preserved.");await process_frame;_check_layout(tag+"/ArcVI-offer")
   action_log.clear();await _tap("foundry_begin");check(action_log==[["foundry_begin",null]],tag+" actual arc offer")
   ui.show_foundry_choice("القالب ليس هويتك. اختر مشاركة الأشكال أو حفظ القوالب." if lang=="ar" else "The template is not your identity. Share forms or preserve templates.");await process_frame;_check_layout(tag+"/choice")
   for choice in ["share_forms","keep_templates"]:
    action_log.clear();await _tap("foundry_decision",choice,true);check(action_log==[["foundry_decision",choice]],tag+" actual choice "+choice)
   ui.show_foundry_review("تم حفظ القرار." if lang=="ar" else "Your decision is preserved.");await process_frame;_check_layout(tag+"/review")
   action_log.clear();await _tap("expeditions_menu");check(action_log==[["expeditions_menu",null]],tag+" actual expeditions opening")
   var ids:Array[int]=[0,1,2,3,4,5,6,7,8,9];var stats:Dictionary={}
   for i in ids:stats[i]={"recovered":i%4,"total":3}
   ui.show_expeditions(ids,stats);await process_frame;_check_layout(tag+"/ten-worlds")
   for i in ids:
    var b:=_find_button("expedition_begin",i,true)
    check(b!=null and not b.disabled,tag+" actual unlocked world "+str(i))
    if b==null:continue
    var previews:=0
    for c:Control in _controls(b):
     if c is TextureRect and c.texture!=null and c.texture.resource_path.begins_with("res://assets/ui/expeditions/"):
      previews+=1;check(c.texture.resource_path.ends_with("sector_%02d.jpg"%(i+1)),tag+" actual exact world artwork "+str(i))
    check(previews==1,tag+" one preview "+str(i))
    action_log.clear();await _tap("expedition_begin",i,true);check(action_log==[["expedition_begin",i]],tag+" actual card input "+str(i))
   var locked_ids:Array[int]=[0,1,2,3,4,5,6,7,8]
   ui.show_expeditions(locked_ids,stats);await process_frame;_check_layout(tag+"/locked tenth")
   var locked:=_find_button("expedition_begin",9,true);check(locked!=null and locked.disabled,tag+" locked tenth")
   for c:Control in _controls(locked):
    if c is TextureRect and c.texture!=null:check(not c.texture.resource_path.begins_with("res://assets/ui/expeditions/"),tag+" no locked art leak")
    if c is Label:check(not c.text in Hud.CampaignCatalog.SECTORS and not c.text in Hud.CampaignCatalog.SECTORS_AR,tag+" no locked name leak")
   action_log.clear();await _tap("expedition_begin",9,true);check(action_log.is_empty(),tag+" locked tenth card cannot open")
   ui.show_game();var sample:=_sample(lang)
   sample.unlocks={"thread":true,"foldframe":true,"slow":true,"meteor":true};sample.lamp_available=false;sample.chapter=19
   sample.chapter_title="الهيكل الثامن عشر" if lang=="ar" else "The Eighteenth Chassis"
   sample.objective="اطوِ الدرع واعبر الممرات" if lang=="ar" else "Fold the armor and cross the service ducts"
   sample.cooldowns={};sample.cooldown_max={};sample.foldframe_compact=false
   ui.update_hud(sample);await process_frame;_check_layout(tag+"/standing")
   check(_find_button("foldframe")!=null and _find_button("inertia")==null and _find_button("prism")==null and _find_button("forge")==null,tag+" only contextual Foldframe slot")
   check(ui._abilities.foldframe.icon.texture!=null,tag+" original Foldframe icon")
   check(ui._abilities.foldframe.caption.text==("اطوِ" if lang=="ar" else "FOLD"),tag+" localized Fold caption")
   action_log.clear();await _tap("foldframe");check(action_log==[["foldframe",null]],tag+" actual Foldframe touch")
   # Starting a normal attack while its cooldown is active must still hold
   # for the next strike. Entering compact explicitly cancels that hold.
   ui.update_hud({"cooldowns":{"arc":.2}});await process_frame
   var at:=_actual_rect(_find_button("attack")).get_center();var tap:=InputEventScreenTouch.new();tap.index=3;tap.position=at;tap.pressed=true
   action_log.clear();vp.push_input(tap,true);await process_frame
   check(action_log==[["attack_hold",true]],tag+" normal cooldown hold retained")
   action_log.clear();ui.update_hud({"foldframe_transition":true,"foldframe_remaining":.14});await process_frame;_check_layout(tag+"/transition")
   check(action_log==[["attack_hold",false]],tag+" held attack cancelled exactly once at transition start")
   check(_find_button("foldframe").disabled and _find_button("attack").disabled and ui._abilities.foldframe.status.text==("تحوّل" if lang=="ar" else "FORMING"),tag+" localized disabled transition with feedback")
   action_log.clear();await _tap("foldframe",null,false,4);check(action_log.is_empty(),tag+" transition ignores repeated fold touch")
   action_log.clear();ui.update_hud({"foldframe_compact":true,"foldframe_transition":false,"foldframe_remaining":0.0});await process_frame;_check_layout(tag+"/compact")
   check(action_log.is_empty(),tag+" no duplicate hold release on compact commit")
   tap=InputEventScreenTouch.new();tap.index=3;tap.position=at;tap.pressed=false
   action_log.clear();vp.push_input(tap,true);await process_frame
   check(action_log.is_empty(),tag+" no stale release after fold")
   check(ui._abilities.foldframe.caption.text==("قف" if lang=="ar" else "STAND"),tag+" localized Stand caption")
   for name in ["attack","pulse","shield","magnet","slow","meteor","thread"]:
    var b:=_find_button(name)
    check(b!=null and b.disabled,tag+" compact disables "+name)
    action_log.clear();await _tap(name);check(action_log.is_empty(),tag+" compact prevents touch "+name)
   action_log.clear();await _tap("foldframe");check(action_log==[["foldframe",null]],tag+" actual Stand touch")
   ui.update_hud({"foldframe_transition":true,"foldframe_remaining":.14});await process_frame;_check_layout(tag+"/unfolding")
   check(_find_button("foldframe").disabled and _find_button("attack").disabled,tag+" unfolding still disables combat")
   ui.update_hud({"foldframe_compact":false,"foldframe_transition":false,"foldframe_remaining":0.0,"cooldowns":{"arc":0.0}});await process_frame;check(not _find_button("attack").disabled,tag+" standing restores combat")
 print("FOUNDRY_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
