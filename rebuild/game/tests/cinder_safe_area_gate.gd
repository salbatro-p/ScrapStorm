extends SceneTree
const Hud=preload("res://ui/hud.gd")
const Safe=preload("res://ui/safe_area.gd")
const Campaign=preload("res://gameplay/campaign.gd")
class InsetHud extends Hud:
 var physical:=Vector2(2408,1080)
 var reported:=Rect2i(0,0,2408,1080)
 func _safe_viewport_rect(full:Vector2)->Rect2:
  return Safe.project_rect(full,physical,reported,true)
var c:=0
var failures:=0
var vp:SubViewport
var ui:InsetHud
func check(ok:bool,label:String)->void:
 c+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func actual_rect(control:Control)->Rect2:
 var xf:=control.get_global_transform_with_canvas()
 return Rect2(xf*Vector2.ZERO,xf*control.size-xf*Vector2.ZERO)
func verify_case(label:String)->void:
 var rect:=ui._safe_rect.grow(0.5)
 var buttons:Array[Rect2]=[]
 for btn in ui._buttons:
  if not is_instance_valid(btn) or not btn.is_visible_in_tree():continue
  var b:=actual_rect(btn)
  var a:=str(btn.get_meta("action_name"))
  check(rect.encloses(b),label+" safe "+a+" "+str(b)+" vs "+str(rect))
  check(ui._button_at(b.get_center())==btn,label+" native hit "+a)
  for prior in buttons:check(not prior.intersects(b),label+" no overlaps "+a)
  buttons.append(b)
 if ui.screen=="game":
  var aim:=actual_rect(ui._hud["crosshair"]).get_center()
  check(aim.distance_to(Vector2(vp.size)*0.5)<0.5,label+" true reticle center")
  var camera:Button=ui._hud["camera_button"]
  var ratio:=ui.physical/Vector2(vp.size)
  var px:=actual_rect(camera).get_center()*ratio
  check(px.x<ui.physical.x-135 and px.x>135,label+" camera outside native 135px side bars")
  if ui.physical==Vector2(2408,1080):
   for name in ["camera_button"]:
    var touch:Rect2=actual_rect(ui._hud[name])
    var physical_size:=touch.size*ratio
    check(physical_size.x>=135 and physical_size.y>=135,label+" camera minimum 48dp")
  print("CAMERA_POINT ",label," ",px)
func run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1605,720);root.add_child(vp);ui=InsetHud.new();vp.add_child(ui)
 await process_frame
 ui.set_touch_controls(true)
 var records=[
  {"name":"A13 full reported","physical":Vector2(2408,1080),"view":Vector2i(1605,720),"raw":Rect2i(0,0,2408,1080)},
  {"name":"A13 right nav","physical":Vector2(2408,1080),"view":Vector2i(1605,720),"raw":Rect2i(0,0,2273,1080)},
  {"name":"A13 left nav","physical":Vector2(2408,1080),"view":Vector2i(1605,720),"raw":Rect2i(135,0,2273,1080)},
  {"name":"A13 bottom nav","physical":Vector2(2408,1080),"view":Vector2i(1605,720),"raw":Rect2i(0,0,2408,945)},
  {"name":"A13 asymmetric cutout","physical":Vector2(2408,1080),"view":Vector2i(1605,720),"raw":Rect2i(210,35,2198,1045)},
  {"name":"HD budget","physical":Vector2(1600,720),"view":Vector2i(1600,720),"raw":Rect2i(0,0,1600,720)},
  {"name":"16:9","physical":Vector2(1280,720),"view":Vector2i(1280,720),"raw":Rect2i(0,0,1280,720)},
  {"name":"stale portrait","physical":Vector2(2408,1080),"view":Vector2i(1605,720),"raw":Rect2i(0,0,1080,2408)}
 ]
 for rec in records:
  vp.size=rec.view;ui.physical=rec.physical;ui.reported=rec.raw
  for lang in ["en","ar"]:
   ui.set_language(lang);var tag:String=str(rec.name)+"/"+str(lang)
   ui.show_meridian_review("تم حفظ القرار" if lang=="ar" else "Meridian completed.");verify_case(tag+"/cinder-offer")
   ui.show_cinder_choice("إيقاع موزع أو احتياطي" if lang=="ar" else "Share its time or reserve a longer hold.");verify_case(tag+"/cinder-choice")
   ui.show_cinder_review("تم حفظ القرار" if lang=="ar" else "Your decision is preserved.");verify_case(tag+"/cinder-review")
   var unlocked:Array[int]=[0,1,2,3,4,5,6,7,8]
   ui.show_expeditions(unlocked,{});verify_case(tag+"/nine-worlds")
   ui.show_game()
   ui.update_hud({"unlocks":{"slow":true,"meteor":true,"thread":true,"inertia":true},"lamp_available":false,"prompt":"تحقق من المستقبل" if lang=="ar" else "Verify receiver","hp":100,"target_name":"رسام الخرائط" if lang=="ar" else "Cartographer","target_hp":200})
   verify_case(tag+"/cinder-anchor")
   var inertia:Button=null
   for b in ui._buttons:
    if str(b.get_meta("action_name",""))=="inertia":inertia=b
   check(is_instance_valid(inertia) and ui._button_at(actual_rect(inertia).get_center())==inertia,tag+" Anchor reachable through actual safe hit test")
   if rec.physical==Vector2(2408,1080):
    for b in ui._buttons:
     if not is_instance_valid(b) or not b.is_visible_in_tree():continue
     var px:Vector2=actual_rect(b).size*(ui.physical/Vector2(vp.size))
     check(px.x>=135 and px.y>=135,tag+" physical 48dp "+str(b.get_meta("action_name",""))+" "+str(px))
     if rec.name=="A13 full reported":print("TOUCH_SIZE ",lang," ",b.get_meta("action_name","")," ",px)
   ui.update_hud({"unlocks":{"slow":true,"meteor":true,"thread":true,"forge":true},"lamp_available":false});verify_case(tag+"/harbor-context")
   ui.update_hud({"unlocks":{"slow":true,"meteor":true,"thread":true},"lamp_available":true});verify_case(tag+"/deep-context")
   if rec.physical==Vector2(2408,1080):
    for b in ui._buttons:
     if not is_instance_valid(b) or not b.is_visible_in_tree():continue
     var px:Vector2=actual_rect(b).size*(ui.physical/Vector2(vp.size))
     check(px.x>=135 and px.y>=135,tag+" deep physical 48dp "+str(b.get_meta("action_name",""))+" "+str(px))
 print("CINDER_SAFE_GATE %d/%d"%[c-failures,c]);quit(1 if failures else 0)
