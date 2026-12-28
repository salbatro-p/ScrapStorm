extends "res://ui/tests/ui_gate.gd"
## Bilingual real touch and responsive UI successor, tests all prior cards too.
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   vp.size=size;await process_frame;ui.set_touch_controls(true);ui.set_language(lang)
   var tag:=str(size)+"/"+str(lang)
   ui.show_foundry_review("تم حفظ القرار." if lang=="ar" else "The Foundry decision is preserved.");await process_frame;_check_layout(tag+"/ArcVII-offer")
   action_log.clear();await _tap("orison_begin");check(action_log==[["orison_begin",null]],tag+" actual Orison offer")
   ui.show_orison_choice("لمن سيُسمع الرد؟" if lang=="ar" else "Choose who will hear the reply.");await process_frame;_check_layout(tag+"/choice")
   for choice in ["all_voices","quiet_interval"]:
    action_log.clear();await _tap("orison_decision",choice,true);check(action_log==[["orison_decision",choice]],tag+" actual choice "+choice)
   ui.show_orison_review("تم حفظ الرد." if lang=="ar" else "The reply is preserved.");await process_frame;_check_layout(tag+"/review")
   action_log.clear();await _tap("expeditions_menu");check(action_log==[["expeditions_menu",null]],tag+" actual expeditions opening")
   var ids:Array[int]=[0,1,2,3,4,5,6,7,8,9,10];var stats:Dictionary={}
   for i in ids:stats[i]={"recovered":i%4,"total":3}
   ui.show_expeditions(ids,stats);await process_frame;_check_layout(tag+"/eleven-worlds")
   for i in ids:
    var b:=_find_button("expedition_begin",i,true)
    check(b!=null and not b.disabled,tag+" unlocked card "+str(i))
    if b==null:continue
    var previews:=0
    for c:Control in _controls(b):
     if c is TextureRect and c.texture!=null and c.texture.resource_path.begins_with("res://assets/ui/expeditions/"):
      previews+=1;check(c.texture.resource_path.ends_with("sector_%02d.jpg"%(i+1)),tag+" exact real world art "+str(i))
    check(previews==1,tag+" one preview "+str(i))
    action_log.clear();await _tap("expedition_begin",i,true);check(action_log==[["expedition_begin",i]],tag+" actual card input "+str(i))
   ids.pop_back();ui.show_expeditions(ids,stats);await process_frame;_check_layout(tag+"/locked-eleventh")
   var locked:=_find_button("expedition_begin",10,true);check(locked!=null and locked.disabled,tag+" locked eleventh")
   for c:Control in _controls(locked):
    if c is TextureRect and c.texture!=null:check(not c.texture.resource_path.begins_with("res://assets/ui/expeditions/"),tag+" no locked art leak")
    if c is Label:check(not c.text in Hud.CampaignCatalog.SECTORS and not c.text in Hud.CampaignCatalog.SECTORS_AR,tag+" no locked name leak")
   action_log.clear();await _tap("expedition_begin",10,true);check(action_log.is_empty(),tag+" locked eleventh rejects actual touch")
   ui.show_game();var sample:=_sample(lang);sample.unlocks={"thread":true,"counterpart":true,"slow":true,"meteor":true};sample.lamp_available=false;sample.chapter=21
   sample.chapter_title="المستمع الغائب" if lang=="ar" else "The Listener Who Was Missing";sample.objective="أعد أثر مسارك وافتح الأختام الثلاثة" if lang=="ar" else "Replay your trace and release all three seals"
   sample.cooldowns={};sample.cooldown_max={};sample.counterpart_inside=false;sample.counterpart_state="idle"
   ui.update_hud(sample);await process_frame;_check_layout(tag+"/lobby")
   check(_find_button("counterpart")!=null and _find_button("foldframe")==null and _find_button("inertia")==null and _find_button("prism")==null and _find_button("forge")==null,tag+" sole contextual slot")
   check(ui._abilities.counterpart.icon.texture!=null,tag+" original counterpart icon")
   check(ui._abilities.counterpart.status.text==("ادخل الساحة" if lang=="ar" else "ENTER COURT"),tag+" explicit enter-court cue")
   for stage in ["idle","recording","ready","playing"]:
    ui.update_hud({"counterpart_inside":true,"counterpart_state":stage,"counterpart_progress":.55});await process_frame;_check_layout(tag+"/"+stage)
    var labels:Dictionary={"idle":["RECORD","سجّل"],"recording":["STOP","أوقف"],"ready":["REPLAY","أعد"],"playing":["CANCEL","ألغِ"]}
    check(ui._abilities.counterpart.caption.text==labels[stage][1 if lang=="ar" else 0],tag+" contextual caption "+stage)
    action_log.clear();await _tap("counterpart");check(action_log==[["counterpart",null]],tag+" one touch action "+stage)
    if stage in ["recording","playing"]:check(ui._abilities.counterpart.status.text=="55%",tag+" live actual progress display "+stage)
   var cues:=[["Enter the receiver court","ادخل ساحة المستقبل"],["RECORD · walk to cyan pad","سجّل · امشِ إلى الفيروزي"],["Reach cyan pad · wait for recording to finish","بلغ الفيروزي · انتظر انتهاء التسجيل"],["REPLAY (18 charge) · reach ivory pad","أعد الأثر (١٨ شحنة) · بلغ العاجي"],["Stand on ivory until the seal opens","قف على العاجي حتى ينفتح الختم"],["Wait for the seal to lift","انتظر ارتفاع الختم"],["Walk through the open seal","اعبر الختم المفتوح سيراً"],["Step back to record a path","تراجع قليلاً لتسجل مساراً"]]
   for cue in cues:
    var localized:String=cue[1] if lang=="ar" else cue[0]
    ui.update_hud({"objective":localized});await process_frame;_check_layout(tag+"/guidance/"+localized)
    check(ui._hud.objective.text==localized,tag+" exact visible guidance")
   ui.update_hud({"unlocks":{"thread":true,"counterpart":false,"slow":true,"meteor":true}});await process_frame;_check_layout(tag+"/ward-complete")
   check(_find_button("counterpart")==null,tag+" completed ward removes unused slot")
 print("ORISON_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
