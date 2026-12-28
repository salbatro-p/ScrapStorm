extends "res://ui/tests/ui_gate.gd"
const Safe=preload("res://ui/safe_area.gd")
const Layout=preload("res://gameplay/touch_layout.gd")
class InsetHud extends Hud:
 var physical:=Vector2(2408,1080)
 var reported:=Rect2i(0,0,2408,1080)
 func _safe_viewport_rect(full:Vector2)->Rect2:
  return Safe.project_rect(full,physical,reported,true)
func _locations()->Dictionary:
 var r:Dictionary={}
 for b:Button in ui._buttons:
  if b.is_visible_in_tree():r[str(b.get_meta("action_name"))]=_actual_rect(b)
 if ui._hud.has("move_guide"):r["move_guide"]=_actual_rect(ui._hud.move_guide)
 r["reticle"]=_actual_rect(ui._hud.crosshair)
 return r
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=InsetHud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 var records=[
  [Vector2i(720,405),Vector2(720,405),Rect2i(0,0,720,405)],
  [Vector2i(960,540),Vector2(960,540),Rect2i(0,0,960,540)],
  [Vector2i(1280,720),Vector2(1280,720),Rect2i(0,0,1280,720)],
  [Vector2i(1600,720),Vector2(1600,720),Rect2i(0,0,1600,720)],
  [Vector2i(1605,720),Vector2(2408,1080),Rect2i(0,0,2273,1080)],
  [Vector2i(1605,720),Vector2(2408,1080),Rect2i(135,0,2273,1080)],
  [Vector2i(1605,720),Vector2(2408,1080),Rect2i(210,35,2198,1045)]
 ]
 var mirrored=["move_guide","sprint","lamp","thread","forge","prism","inertia","counterpart","foldframe","attack","magnet","pulse","shield","slow","meteor"]
 for record in records:
  vp.size=record[0];ui.physical=record[1];ui.reported=record[2];await process_frame
  for lang in ["en","ar"]:
   ui.set_language(lang);ui.set_touch_controls(true)
   for context in ["initial","deep","forge","prism","inertia","foldframe","counterpart"]:
    var data:Dictionary={"unlocks":{"slow":context!="initial","meteor":context!="initial","thread":context!="initial" and context!="deep"},"lamp_available":context=="deep","prompt":"INTERACT" if lang=="en" else "تفاعل","hp":100}
    if context not in ["initial","deep"]:data.unlocks[context]=true
    var tag:="%s/%s/%s"%[str(record[2]),lang,context]
    ui.set_runtime_preferences({"touch_layout":"right_aim"});ui.show_game();ui.update_hud(data);await process_frame
    var standard:=_locations();_check_layout(tag+"/standard")
    ui.set_runtime_preferences({"touch_layout":"left_aim"});await process_frame
    var swapped:=_locations();_check_layout(tag+"/left")
    check(swapped.keys()==standard.keys(),tag+" exact actions")
    for name:String in standard:
     if not swapped.has(name):continue
     var original:Rect2=standard[name]
     var expected:=original
     if name in mirrored:
      expected.position.x=ui._safe_rect.position.x*2+ui._safe_rect.size.x-original.end.x
     check(expected.position.distance_to(swapped[name].position)<.05 and expected.size.distance_to(swapped[name].size)<.05,tag+" geometry "+name)
    for b:Button in ui._buttons:
     if b.is_visible_in_tree():
      var pos:=_actual_rect(b).get_center()
      check(ui._safe_rect.grow(.5).encloses(_actual_rect(b)) and ui._button_at(pos)==b,tag+" safe hit "+str(b.get_meta("action_name")))
    action_log.clear();await _tap("pulse");check(action_log==[["pulse",null]],tag+" mirrored actual pulse")
   ui.show_settings()
   for page in ["general","display","comfort","audio"]:
    ui._settings_page=page;ui._rebuild();await process_frame;_check_layout("settings/"+lang+"/"+page+"/"+str(record[2]))
    if page=="display":check(_find_button("volume")==null and _find_button("touch_layout","left_aim",true)!=null,"display only controls")
    if page=="audio":check(_find_button("volume",50,true)!=null,"sound still in audio")
    for b:Button in ui._buttons:
     if b.is_visible_in_tree():
      check(ui._safe_rect.grow(.5).encloses(_actual_rect(b)),"settings bounds "+str(b.get_meta("action_name")))
      if record[1]==Vector2(2408,1080):
       var physical_size:Vector2=_actual_rect(b).size*(Vector2(record[1])/Vector2(vp.size))
       check(physical_size.x>=135 and physical_size.y>=135,"A13 135px target "+str(b.get_meta("action_name"))+" "+str(physical_size))
   ui.set_touch_controls(false);ui.show_game();await process_frame
   var desktop_left:=_locations();ui.set_runtime_preferences({"touch_layout":"right_aim"});await process_frame
   check(desktop_left==_locations(),"desktop geometry independent")
 vp.queue_free();await process_frame
 print("TOUCH_LAYOUT_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if failures else 0)
