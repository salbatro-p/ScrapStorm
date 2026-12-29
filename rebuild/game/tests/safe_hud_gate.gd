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
  if ui.physical==Vector2(2408,1080):
   for ability in ["attack","sprint","flight","power_next"]:
    if not ui._abilities.has(ability):continue
    var touch:=actual_rect(ui._abilities[ability].button)
    var physical_size:=touch.size*ratio
    check(physical_size.x>=135 and physical_size.y>=135,label+" target 48dp "+ability)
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
   ui.show_menu(false);verify_case(tag+"/menu")
   ui.show_menu(true);verify_case(tag+"/continue")
   ui._dispatch("new_game_confirm",null);verify_case(tag+"/confirm")
   ui.show_challenge();verify_case(tag+"/challenge")
   ui.show_menu(true);ui._dispatch("developer_menu",null);verify_case(tag+"/developer_page_1")
   ui._dispatch("developer_page",1);verify_case(tag+"/developer_page_2")
   ui._dispatch("developer_page",2);verify_case(tag+"/developer_page_3")
   ui.show_exit_confirm();verify_case(tag+"/exit")
   ui.show_settings();verify_case(tag+"/settings")
   ui._dispatch("settings_display",null);verify_case(tag+"/display")
   ui.show_chapter(1,"Signal 12","Discover the truth.");verify_case(tag+"/chapter")
   ui.show_game();ui.update_hud({"unlock":{},"unlocks":{"pulse":true,"slow":true,"meteor":true},"lamp_available":true,"prompt":"Interact","hp":100,"target_name":"Roof lock","target_hp":72});verify_case(tag+"/game")
   ui.update_hud({"unlocks":{"pulse":true,"slow":true,"meteor":true,"thread":true},"lamp_available":false});verify_case(tag+"/afterlight-thread")
   ui.update_hud({"unlocks":{"pulse":true,"slow":true,"meteor":true,"thread":true},"lamp_available":true});verify_case(tag+"/afterlight-lamp-thread")
   ui.update_hud({"unlocks":{"pulse":true,"slow":true,"meteor":true,"thread":true,"forge":true},"lamp_available":false});verify_case(tag+"/harbor-forge")
   ui.show_pause();verify_case(tag+"/pause")
   var campaign=Campaign.new();campaign.language=lang;ui.show_shop(campaign.shop_items(),100);verify_case(tag+"/shop")
   ui._dispatch("shop_next",null);verify_case(tag+"/shop2")
   ui.show_ending("The command seal is broken.");verify_case(tag+"/ending")
   ui.show_episode_offer("The Reply.");verify_case(tag+"/episode")
   ui.show_archive_choice("The witness record.");verify_case(tag+"/archive_choice")
   ui.show_archive_review("Afterlight complete.");verify_case(tag+"/archive_review")
   ui.show_archive_review("Harbor available.",true);verify_case(tag+"/harbor_offer")
   ui.show_harbor_choice("The ledger.");verify_case(tag+"/harbor_choice")
   ui.show_harbor_review("Harbor complete.");verify_case(tag+"/harbor_review")
   ui.show_cinematic("The signal.",.2,true);verify_case(tag+"/cinematic")
   ui.show_notice("Notice","Body","Continue","chapter_begin",null);verify_case(tag+"/notice")
 print("SAFE_HUD_GATE %d/%d"%[c-failures,c]);quit(1 if failures else 0)
