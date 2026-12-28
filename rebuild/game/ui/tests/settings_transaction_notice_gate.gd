extends "res://ui/tests/ui_gate.gd"
const Safe=preload("res://ui/safe_area.gd")
class InsetHud extends Hud:
 var physical:=Vector2(2408,1080)
 var reported:=Rect2i(0,0,2408,1080)
 func _safe_viewport_rect(full:Vector2)->Rect2:return Safe.project_rect(full,physical,reported,true)
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=InsetHud.new();vp.add_child(ui);ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for rec in [[Vector2i(720,405),Vector2(720,405),Rect2i(0,0,720,405)],[Vector2i(960,540),Vector2(960,540),Rect2i(0,0,960,540)],[Vector2i(1280,720),Vector2(1280,720),Rect2i(0,0,1280,720)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(0,0,2273,1080)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(135,0,2273,1080)]]:
  vp.size=rec[0];ui.physical=rec[1];ui.reported=rec[2];await process_frame
  for lang in ["en","ar"]:
   ui.set_language(lang)
   for mobile in [true,false]:
    ui.set_touch_controls(mobile)
    ui.show_notice("SETTING NOT SAVED" if lang=="en" else "لم يُحفظ الإعداد","This setting has not changed. Check available storage, then try again." if lang=="en" else "لم يتغير هذا الإعداد. تحقق من المساحة المتاحة ثم حاول مجدداً.","RETURN" if lang=="en" else "عودة","settings_error_back")
    await process_frame
    var tag:String=str(rec[2])+"/"+str(lang)+"/"+str(mobile)
    _check_layout(tag,mobile)
    if mobile and rec[1]==Vector2(2408,1080):
     var b:=_find_button("settings_error_back")
     var physical_size:=_actual_rect(b).size*(Vector2(rec[1])/Vector2(vp.size))
     check(physical_size.x>=135 and physical_size.y>=135,tag+" native reference 48dp target")
    action_log.clear();await _tap("settings_error_back")
    check(action_log==[["settings_error_back",null]],tag+" one real return action")
 vp.queue_free();await process_frame;print("SETTINGS_TRANSACTION_NOTICE_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if failures else 0)
