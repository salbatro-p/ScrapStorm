extends "res://ui/tests/ui_gate.gd"
## New arc screens and real touch events reuse the established base layout
## checks, while the original 14,065-check UI gate remains unchanged.
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(name:String,value:Variant):action_log.append([name,value]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   vp.size=size;await process_frame;ui.set_touch_controls(true);ui.set_language(lang)
   var tag:=str(size)+"/"+str(lang)
   ui.show_harbor_review("المرفأ مكتمل. اكتشف الإشارة التالية." if lang=="ar" else "Harbor complete. Follow the next signal.");await process_frame
   _check_layout(tag+"/harbor-review")
   action_log.clear();await _tap("meridian_begin");check(action_log==[["meridian_begin",null]],tag+" real new Arc button")
   ui.show_meridian_choice("يحتوي الأرشيف على مسودات لا أوامر. انشر الخرائط ليختار القادمون طرقهم." if lang=="ar" else "The archive contains drafts, not commands. Publish the maps so later crews can choose their own routes.")
   await process_frame;_check_layout(tag+"/meridian-choice")
   # Verify the reward text does not sit behind the choice button.
   for label:Control in _controls(ui._frame):
    if label is Label and (str(label.text).begins_with("Prism Link costs") or str(label.text).begins_with("0.50s") or str(label.text).begins_with("تكلفة رابط") or str(label.text).begins_with("حماية نصف")):
     for choice in ui._buttons:
      if str(choice.get_meta("action_name",""))=="meridian_decision":check(not _actual_rect(label).intersects(_actual_rect(choice)),tag+" reward text separated from button "+str(label.text)+" label="+str(_actual_rect(label))+" button="+str(_actual_rect(choice)))
   var titles:Array[Control]=[];var rewards:Array[Control]=[]
   for label:Control in _controls(ui._frame):
    if label is Label:
     if str(label.text) in ["PUBLISH THE MAPS","KEEP ONE CORRIDOR","انشر الخرائط","احتفظ بممر"]:titles.append(label)
     elif str(label.text).begins_with("Prism Link costs") or str(label.text).begins_with("0.50s") or str(label.text).begins_with("تكلفة رابط") or str(label.text).begins_with("حماية نصف"):rewards.append(label)
   check(titles.size()==2 and rewards.size()==2,tag+" actual title and reward labels")
   for title in titles:
    for reward in rewards:check(not _actual_rect(title).intersects(_actual_rect(reward)),tag+" title and reward vertical separation")
   for decision in ["broadcast","shelter"]:
    action_log.clear();await _tap("meridian_decision",decision,true)
    check(action_log==[["meridian_decision",decision]],tag+" native choice "+decision)
   ui.show_meridian_review("عدسة الأفق: تكلفة رابط المنشور ٥ شحنات." if lang=="ar" else "Horizon Lens: Prism Link costs 5 charge.");await process_frame
   _check_layout(tag+"/meridian-review")
   action_log.clear();await _tap("meridian_explore");check(action_log==[["meridian_explore",null]],tag+" native return to world")
   ui.show_game();var sample:=_sample(lang)
   sample.unlocks={"slow":true,"meteor":true,"thread":true,"prism":true}
   sample.lamp_available=false;sample.boss_name="رسام الخرائط · موجة حلقية · حاجز المنشور" if lang=="ar" else "The Cartographer · RINGWAVE · PRISM WARD"
   sample.chapter=16;sample.chapter_title="الرد الأخير" if lang=="ar" else "The Last Reply"
   sample.objective="اهزم رسام الخرائط ثم اتخذ القرار" if lang=="ar" else "Defeat the Cartographer, then decide"
   sample.cooldowns={"prism":0.0};sample.cooldown_max={"prism":.65}
   ui.update_hud(sample);await process_frame;_check_layout(tag+"/meridian-game")
   check(_find_button("prism")!=null and _find_button("forge")==null and _find_button("thread")!=null,tag+" unique contextual slot preserves Echo Thread")
   check(ui._abilities.prism.icon.texture!=null,tag+" authored Prism icon")
   action_log.clear();await _tap("prism");check(action_log==[["prism",null]],tag+" native Prism action")
   ui.update_hud({"cooldowns":{"prism":.4},"cooldown_max":{"prism":.65}});await process_frame
   check(_find_button("prism").disabled and absf(ui._abilities.prism.dial.amount-(.4/.65))<.012,tag+" actual cooldown state")
   action_log.clear();await _tap("prism");check(action_log.is_empty(),tag+" blocked cooldown no action")
   ui.update_hud({"unlocks":{"slow":true,"meteor":true,"thread":true,"forge":true}});await process_frame;_check_layout(tag+"/harbor-context")
   check(_find_button("forge")!=null and _find_button("prism")==null,tag+" old Forge restored in Harbor")
  # Desktop controls are also actual layout, not a forced mobile button grid.
  if size.x>=1280:
   ui.set_touch_controls(false);ui.show_game();var d:=_sample("en");d.unlocks={"slow":true,"meteor":true,"thread":true,"prism":true};d.lamp_available=false
   ui.update_hud(d);await process_frame;_check_layout(str(size)+"/desktop/meridian",false)
   check(_find_button("prism")!=null and _find_button("forge")==null,"desktop Prism available")
 print("MERIDIAN_UI_GATE ",checks-failures.size(),"/",checks," states=",diagnostics.size()," failures=",JSON.stringify(failures))
 quit(1 if not failures.is_empty() else 0)
