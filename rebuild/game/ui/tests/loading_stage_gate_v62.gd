extends "res://ui/tests/ui_gate.gd"
## Real staged loading feedback; 2 named phases, no invented % or interactive skip.
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   vp.size=size;await process_frame;ui.set_touch_controls(true);ui.set_language(lang)
   for sector in [0,4,9,10,-1]:
    var tag:String=str(size)+"/"+str(lang)+"/"+str(sector)
    ui.show_loading(sector);ui.mark_loading_warming();await process_frame;_check_layout(tag+"/preparing")
    check(not ui._loading_warming,tag+" no premature warm status")
    check(ui.screen=="loading" and not ui._loading_built and ui._buttons.is_empty(),tag+" honest noninteractive preparation")
    check(ui._hud.load_status_0.text==("قيد التهيئة" if lang=="ar" else "PREPARING") and ui._hud.load_status_1.text==("في الانتظار" if lang=="ar" else "WAITING"),tag+" actual localized statuses")
    var n0:Rect2=_actual_rect(ui._hud.load_number_0);var s0:Rect2=_actual_rect(ui._hud.load_status_0)
    check((n0.position.x>s0.position.x) if lang=="ar" else (n0.position.x<s0.position.x),tag+" visual order mirrors the language")
    var wanted:String=(Hud.CampaignCatalog.SECTORS_AR[sector] if lang=="ar" else Hud.CampaignCatalog.SECTORS[sector]) if sector>=0 else ("تهيئة العالم" if lang=="ar" else "PREPARING THE WORLD")
    var titles:=0
    for c in _controls(ui._frame):
     if c is Label and c.text==wanted:titles+=1
    check(titles==1,tag+" real exact sector name, no other world leak")
    var old_label:Label=ui._hud.load_status_0
    ui.mark_loading_built();await process_frame;_check_layout(tag+"/render")
    check(ui._loading_built and ui._hud.load_status_0==old_label and ui._hud.load_status_0.text==("مكتمل" if lang=="ar" else "COMPLETE") and ui._hud.load_status_1.text==("قيد الرسم" if lang=="ar" else "DRAWING"),tag+" actual completed CPU phase, next still pending, no rebuild")
    ui.mark_loading_built();await process_frame;check(ui._hud.load_status_0==old_label,tag+" duplicate completion idempotent")
    ui.mark_loading_warming();await process_frame;_check_layout(tag+"/warm")
    check(ui._loading_warming and ui._hud.load_status_0==old_label and ui._hud.load_status_1.text==("مكتمل" if lang=="ar" else "COMPLETE"),tag+" actual first frame complete, preparing effects")
    check(ui._hud.load_footer.text==("تهيئة المؤثرات البصرية قبل اللعب." if lang=="ar" else "Preparing visual effects before play."),tag+" truthful localized warmup footer")
    ui.mark_loading_warming();await process_frame;check(ui._hud.load_status_0==old_label,tag+" warm stage idempotent")
    ui.show_menu(false);await process_frame;ui.mark_loading_built();ui.mark_loading_warming();check(ui.screen=="menu",tag+" late loading completion cannot overwrite menu")
 print("LOADING_STAGE_V62_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
