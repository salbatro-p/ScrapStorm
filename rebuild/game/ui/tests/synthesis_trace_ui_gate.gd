extends "res://ui/tests/ui_gate.gd"
const Campaign=preload("res://gameplay/campaign.gd")
const Records=preload("res://gameplay/field_record_catalog.gd")
const Safe=preload("res://ui/safe_area.gd")
class InsetHud extends Hud:
 var physical:=Vector2(2408,1080)
 var reported:=Rect2i(0,0,2408,1080)
 func _safe_viewport_rect(full:Vector2)->Rect2:return Safe.project_rect(full,physical,reported,true)
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=InsetHud.new();vp.add_child(ui);await process_frame
 for rec in [[Vector2i(720,405),Vector2(720,405),Rect2i(0,0,720,405)],[Vector2i(960,540),Vector2(960,540),Rect2i(0,0,960,540)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(0,0,2273,1080)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(135,0,2273,1080)]]:
  vp.size=rec[0];ui.physical=rec[1];ui.reported=rec[2];await process_frame
  for lang in ["en","ar"]:
   ui.set_language(lang);ui.set_touch_controls(true);ui.set_runtime_preferences({"language":lang,"reduced_motion":true})
   for decision in ["all_voices","quiet_interval"]:
    var c:=Campaign.new();var fields:Dictionary={};var rows:=Records.afterwords()
    for i in range(rows.size()):
     fields[rows[i].id]=true
     if i%2==0:fields[rows[i].anchor_record]=true
    if decision=="all_voices":
     fields["harbor_vault"]=true;fields["cinder_reserve"]=true
    check(c.restore({"version":1,"chapter":21,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","foundry_decision":"share_forms","orison_decision":decision,"field_records":fields,"has_checkpoint":true,"upgrades":{},"scrap":110}),"valid UI-only trace fixture")
    c.language=lang;ui.show_synthesis(c.synthesis_record());await process_frame
    var tag:String=str(rec[0])+"/"+lang+"/"+decision
    _check_layout(tag+"/ledger")
    ui.show_synthesis_trace();await process_frame
    var page_count:=13 if decision=="all_voices" else 11
    check(ui._synthesis.traces.size()==page_count,tag+" optional evidence count")
    for i in range(page_count):
     _check_layout(tag+"/trace-"+str(i))
     check(ui._synthesis_trace_index==i,tag+" actual page "+str(i))
     if i<page_count-1:ui.advance_synthesis_trace(1);await process_frame
    check(_find_button("synthesis_trace_back")!=null,tag+" return action")
    ui.return_synthesis();await process_frame;check(ui.screen=="synthesis",tag+" return retains ledger")
 vp.queue_free();await process_frame
 print("SYNTHESIS_TRACE_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if failures else 0)
