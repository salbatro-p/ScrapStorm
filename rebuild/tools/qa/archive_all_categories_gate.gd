extends "res://ui/tests/ui_gate.gd"
const Campaign=preload("res://gameplay/campaign.gd")
const Records=preload("res://gameplay/field_record_catalog.gd")
const Main=preload("res://main.gd")
const Safe=preload("res://ui/safe_area.gd")
class InsetHud extends Hud:
 var physical:=Vector2(2408,1080)
 var reported:=Rect2i(0,0,2408,1080)
 func _safe_viewport_rect(full:Vector2)->Rect2:return Safe.project_rect(full,physical,reported,true)
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=InsetHud.new();vp.add_child(ui);await process_frame
 var fields:Dictionary={};var echoes:Dictionary={}
 for row:Dictionary in Records.RECORDS:fields[row.id]=true
 for i in range(11):echoes["%d:signal"%i]=true
 var screens:=0
 for choice in ["all_voices","quiet_interval"]:
  var c:=Campaign.new()
  check(c.restore({"version":1,"chapter":21,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","foundry_decision":"share_forms","orison_decision":choice,"field_records":fields,"echoes":echoes,"has_checkpoint":true,"upgrades":{},"scrap":110}),"valid all-discovered layout fixture")
  for rec in [[Vector2i(720,405),Vector2(720,405),Rect2i(0,0,720,405)],[Vector2i(960,540),Vector2(960,540),Rect2i(0,0,900,540)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(0,0,2273,1080)]]:
   vp.size=rec[0];ui.physical=rec[1];ui.reported=rec[2];await process_frame
   for lang in ["en","ar"]:
    c.language=lang;ui.set_language(lang);ui.set_touch_controls(true)
    var rows:=c.archive_entries(Main.ECHOES)
    for category in ["story","echo","relic","decision"]:
     ui.show_archive(rows);ui._archive_filter=category
     var filtered:Array=rows.filter(func(row):return row.category==category)
     for i in range(filtered.size()):
      ui._archive_page=floori(float(i)/ui._archive_page_size());ui._archive_selected=i;ui._rebuild();await process_frame
      var tag:String=str(rec[0])+"/"+lang+"/"+choice+"/"+category+"-"+str(i)
      _check_layout(tag);screens+=1
      check(ui._hud.archive_body.text==filtered[i].body,tag+" exact full selected text")
      check(_find_button("archive_entry",i,true)!=null,tag+" selected item physically present")
 vp.queue_free();await process_frame
 print("ARCHIVE_ALL_CATEGORIES_GATE ",checks-failures.size(),"/",checks," screens=",screens," failures=",JSON.stringify(failures));quit(1 if failures else 0)
