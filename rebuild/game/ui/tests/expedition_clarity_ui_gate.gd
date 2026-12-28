extends "res://ui/tests/ui_gate.gd"
const Safe=preload("res://ui/safe_area.gd")
const Catalog=preload("res://gameplay/campaign.gd")
class InsetHud extends Hud:
 var physical:=Vector2(2408,1080)
 var reported:=Rect2i(0,0,2408,1080)
 func _safe_viewport_rect(full:Vector2)->Rect2:
  return Safe.project_rect(full,physical,reported,true)
func check_physical(label:String)->void:
 if ui.physical!=Vector2(2408,1080):return
 for b:Button in ui._buttons:
  if b.is_visible_in_tree():
   var actual:Vector2=_actual_rect(b).size*(Vector2(ui.physical)/Vector2(vp.size))
   check(actual.x>=135 and actual.y>=135,label+" 135px "+str(b.get_meta("action_name"))+" "+str(actual))
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=InsetHud.new();vp.add_child(ui);await process_frame
 var c:=Catalog.new()
 check(c.restore({"version":1,"chapter":21,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","foundry_decision":"share_forms","has_checkpoint":true,"upgrades":{},"scrap":300}),"valid visual fixture")
 for rec in [[Vector2i(720,405),Vector2(720,405),Rect2i(0,0,720,405)],[Vector2i(960,540),Vector2(960,540),Rect2i(0,0,960,540)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(0,0,2273,1080)]]:
  vp.size=rec[0];ui.physical=rec[1];ui.reported=rec[2];await process_frame
  for lang in ["en","ar"]:
   c.language=lang;ui.set_language(lang);ui.set_touch_controls(true)
   var tag:String=str(rec[0])+"/"+str(lang)
   ui.show_expeditions(c.expedition_sectors(),c.expedition_stats());await process_frame;_check_layout(tag+"/destinations");check_physical(tag+"/destinations")
   ui.set_expedition_context(true,3,35);ui.show_game();ui.update_hud({"scrap":303,"unlocks":{"slow":true,"meteor":true,"thread":true,"prism":true}});await process_frame;_check_layout(tag+"/game")
   ui.show_pause();await process_frame;_check_layout(tag+"/pause");check_physical(tag+"/pause")
   check(ui._expedition_discoveries==3 and ui._expedition_saved_scrap==35,tag+"/visible saved counters")
   ui.show_shop(c.shop_items(),c.scrap);await process_frame;_check_layout(tag+"/shop");check_physical(tag+"/shop")
   ui._shop_page=1;ui._rebuild();await process_frame;_check_layout(tag+"/shop-page2");check_physical(tag+"/shop-page2")
   ui.show_notice("SETTING NOT SAVED" if lang=="en" else "لم يُحفظ الإعداد","The touch layout has not changed. Check available storage, then try again." if lang=="en" else "لم يتغير توزيع أزرار اللمس. تحقق من المساحة المتاحة ثم حاول مجدداً.","RETURN" if lang=="en" else "عودة","settings_error_back")
   await process_frame;_check_layout(tag+"/settings-error");check_physical(tag+"/settings-error")
   ui.set_expedition_context(false);ui.show_game();await process_frame;_check_layout(tag+"/story-game")
   check(not ui._expedition_active and ui._expedition_saved_scrap==0 and ui._expedition_discoveries==0,tag+" no stale run counters")
 vp.queue_free();await process_frame
 print("EXPEDITION_CLARITY_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if failures else 0)
