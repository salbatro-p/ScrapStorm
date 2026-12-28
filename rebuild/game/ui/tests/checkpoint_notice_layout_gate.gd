extends "res://ui/tests/ui_gate.gd"
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  vp.size=size;await process_frame
  for lang in ["en","ar"]:
   for mobile in [true,false]:
    ui.set_touch_controls(mobile);ui.set_language(lang)
    ui.show_notice("CHECKPOINT NOT SAVED" if lang=="en" else "لم يُحفظ التقدم","This change was not saved. Check available storage, then return and try again." if lang=="en" else "لم يُحفظ هذا التغيير. تحقق من المساحة المتاحة ثم عد وحاول مجدداً.","RETURN" if lang=="en" else "عودة","checkpoint_back")
    await process_frame
    var tag:="%dx%d/%s/%s"%[size.x,size.y,lang,str(mobile)]
    _check_layout(tag,mobile)
    check(_find_button("checkpoint_back")!=null,tag+" visible return")
    action_log.clear();await _tap("checkpoint_back")
    check(action_log==[["checkpoint_back",null]],tag+" one actual input action")
    ui.show_notice("CHECKPOINT UNAVAILABLE" if lang=="en" else "تعذر فتح نقطة الحفظ","No verified checkpoint could be read. Existing save files have not been changed. Return to the title and try again." if lang=="en" else "تعذر قراءة نقطة حفظ موثوقة. لم تتغير ملفات الحفظ الموجودة. عد إلى القائمة وحاول مجدداً.","RETURN TO TITLE" if lang=="en" else "العودة للقائمة","checkpoint_read_back")
    await process_frame;_check_layout(tag+"/read",mobile)
    check(_find_button("checkpoint_read_back")!=null,tag+" read error return")
    action_log.clear();await _tap("checkpoint_read_back")
    check(action_log==[["checkpoint_read_back",null]],tag+" one read error action")
 print("CHECKPOINT_NOTICE_LAYOUT_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if failures else 0)
