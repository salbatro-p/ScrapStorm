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
 witness=InputWitness.new();vp.add_child(witness);ui=InsetHud.new();vp.add_child(ui);ui.action.connect(func(name:String,value:Variant):action_log.append([name,value]));await process_frame
 for rec in [[Vector2i(720,405),Vector2(720,405),Rect2i(0,0,720,405)],[Vector2i(960,540),Vector2(960,540),Rect2i(0,0,960,540)],[Vector2i(1280,720),Vector2(1280,720),Rect2i(0,0,1280,720)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(0,0,2273,1080)],[Vector2i(1605,720),Vector2(2408,1080),Rect2i(135,0,2273,1080)]]:
  vp.size=rec[0];ui.physical=rec[1];ui.reported=rec[2];await process_frame
  for lang in ["en","ar"]:
   ui.set_language(lang);ui.set_touch_controls(true)
   for decision in ["all_voices","quiet_interval"]:
    var c:=Campaign.new()
    var fields:Dictionary={}
    for row:Dictionary in Records.afterwords():fields[row.id]=true
    check(c.restore({"version":1,"chapter":21,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","foundry_decision":"share_forms","orison_decision":decision,"field_records":fields,"has_checkpoint":true,"upgrades":{},"scrap":110}),"valid UI-only completed fixture")
    c.language=lang
    ui.set_runtime_preferences({"language":lang,"reduced_motion":true})
    var tag:String=str(rec[0])+"/"+lang+"/"+decision
    ui.show_orison_review("The Empty Signature is ready." if lang=="en" else "اكتمل التوقيع الفارغ.",true);await process_frame
    _check_layout(tag+"/review")
    check(_find_button("synthesis")!=null,tag+" real reveal button exists")
    ui.show_synthesis(c.synthesis_record());await process_frame
    _check_layout(tag+"/synthesis")
    check(ui.screen=="synthesis" and ui._synthesis.marks.size()==11,tag+" full real mark data")
    var count:=0
    for label:Label in ui._frame.find_children("*","Label",true,false):
     if label.text==( "UNASSIGNED" if lang=="en" else "فارغ"):count+=1
    check(count==1,tag+" one actual empty slot")
    check(_find_button("synthesis_back")!=null,tag+" back available")
    # Regular motion setting still exposes complete text and back immediately.
    ui.set_runtime_preferences({"reduced_motion":false});ui.show_synthesis(c.synthesis_record());await process_frame
    _check_layout(tag+"/animated-layout")
    check(_find_button("synthesis_back")!=null,tag+" animation never blocks return")
 # Verify the production reveal actually animates and finishes;
 # separately assure reduced motion bypasses the fade.
 var saved_data:Dictionary=ui._synthesis.duplicate(true)
 ui.set_runtime_preferences({"reduced_motion":false});ui.show_synthesis(saved_data)
 var slot:Control=ui._frame.get_node("WitnessSlot_12");var conclusion:Control=ui._frame.get_node("SynthesisConclusion")
 check(slot.modulate.a<.5 and conclusion.modulate.a<.5,"actual final blank and conclusion initially fade")
 await create_timer(1.35).timeout
 check(is_equal_approx(slot.modulate.a,1.0) and is_equal_approx(conclusion.modulate.a,1.0),"actual reveal tween completes")
 ui.set_runtime_preferences({"reduced_motion":true});ui.show_synthesis(saved_data)
 check(is_equal_approx(ui._frame.get_node("WitnessSlot_12").modulate.a,1.0) and is_equal_approx(ui._frame.get_node("SynthesisConclusion").modulate.a,1.0),"reduced motion reveals immediately")
 vp.queue_free();await process_frame
 print("SYNTHESIS_UI_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if failures else 0)
