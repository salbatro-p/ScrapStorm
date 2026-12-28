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
 var c:=Campaign.new();var fields:Dictionary={};var echoes:Dictionary={}
 for row:Dictionary in Records.RECORDS:fields[row.id]=true
 for i in range(11):echoes["%d:signal"%i]=true
 check(c.restore({"version":1,"chapter":21,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","foundry_decision":"share_forms","orison_decision":"all_voices","field_records":fields,"echoes":echoes,"has_checkpoint":true,"upgrades":{},"scrap":110}),"valid all-discovered layout fixture")
 var screens:=0
 for rec in [[Vector2i(720,405),Vector2(720,405),Rect2i(0,0,720,405)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(0,0,2273,1080)]]:
  vp.size=rec[0];ui.physical=rec[1];ui.reported=rec[2];await process_frame
  for lang in ["en","ar"]:
   c.language=lang;ui.set_language(lang);ui.set_touch_controls(true)
   var rows:=c.archive_entries(Main.ECHOES)
   var filtered:Array=rows.filter(func(row):return row.category=="echo")
   check(filtered.size()==45,"all 33 records, 11 echoes and one derived synthesis accounted for "+lang)
   ui.show_archive(rows);ui._archive_filter="echo"
   for i in range(filtered.size()):
    ui._archive_page=floori(float(i)/ui._archive_page_size());ui._archive_selected=i;ui._rebuild();await process_frame
    var tag:String=str(rec[0])+"/"+lang+"/echo-"+str(i)
    _check_layout(tag);screens+=1
    check(ui._hud.archive_body.text==filtered[i].body,tag+" exact full selected text")
    check(_find_button("archive_entry",i,true)!=null,tag+" selected item physically present")
   check(filtered[-1].get("id","")=="afterword_synthesis","derived synthesis is last echo")
 # Exercise real touch events instead of setting UI state directly.
 vp.size=Vector2i(720,405);ui.physical=Vector2(720,405);ui.reported=Rect2i(0,0,720,405);await process_frame
 for lang in ["en","ar"]:
  c.language=lang;ui.set_language(lang);ui.show_archive(c.archive_entries(Main.ECHOES));await process_frame
  await _tap("archive_filter","echo",true)
  check(ui._archive_filter=="echo" and ui._archive_selected==0,lang+" real filter")
  var per:int=ui._archive_page_size()
  check(per==2,lang+" compact page fits two large rows")
  await _tap("archive_entry",1,true)
  check(ui._archive_selected==1,lang+" real second row")
  await _tap("archive_next")
  check(ui._archive_page==1 and ui._archive_selected==per,lang+" next actual touch")
  await _tap("archive_entry",3,true)
  check(ui._archive_selected==3,lang+" actual second page row")
  var retained:String=ui._hud.archive_body.text
  vp.size=Vector2i(1605,720);ui.physical=Vector2(2408,1080);ui.reported=Rect2i(0,0,2273,1080);await process_frame;ui._rebuild();await process_frame
  check(ui._archive_page_size()==3 and ui._archive_page==1 and ui._archive_selected==3,lang+" expanded layout preserves selection")
  check(ui._hud.archive_body.text==retained,lang+" expanded same body")
  vp.size=Vector2i(720,405);ui.physical=Vector2(720,405);ui.reported=Rect2i(0,0,720,405);await process_frame;ui._rebuild();await process_frame
  check(ui._archive_page_size()==2 and ui._archive_page==1 and ui._archive_selected==3,lang+" compact resize preserves selection")
  await _tap("archive_prev")
  check(ui._archive_page==0 and ui._archive_selected==0,lang+" previous real touch")
  for j in range(1,ceili(45.0/per)):
   await _tap("archive_next")
   check(ui._archive_page==j and ui._archive_selected==j*per,lang+" actual page "+str(j))
  check(_find_button("archive_next").disabled and ui._archive_selected==44,lang+" final page has last entry and no next")
  await _tap("archive_filter","decision",true)
  check(ui._archive_filter=="decision" and ui._archive_page==0 and ui._archive_selected==0,lang+" filter resets page")
 vp.queue_free();await process_frame
 print("ARCHIVE_FULL_GATE ",checks-failures.size(),"/",checks," screens=",screens," failures=",JSON.stringify(failures));quit(1 if failures else 0)
