extends "res://ui/tests/ui_gate.gd"
const Catalog=preload("res://gameplay/campaign.gd")
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 var counts:=[Catalog.CHAPTERS.size(),Catalog.SECTORS.size()]
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   for touch in [false,true]:
    vp.size=size;await process_frame;ui.set_touch_controls(touch);ui.set_language(lang);ui.show_menu(false);await process_frame
    var tag:="%s/%s/%s"%[size,lang,touch]
    var wanted:=("%d CHAPTERS  /  %d SECTORS"%counts) if lang=="en" else ("الفصول: %d  /  المناطق: %d"%counts)
    var matched:Array[Label]=[]
    for c:Control in _controls(ui._frame):
     if c is Label and c.text==wanted:matched.append(c)
    check(matched.size()==1,tag+" exactly one real campaign count label from actual catalog")
    for label in matched:
     check(_actual_rect(label).size.x>0 and _actual_rect(label).size.y>0,tag+" actual count geometry")
     for b in ui._buttons:check(not _actual_rect(label).intersects(_actual_rect(b)),tag+" count clear of "+str(b.get_meta("action_name","")))
    _check_layout(tag+"/clean-install")
    ui.show_menu(true);await process_frame
    var found:=false
    for c:Control in _controls(ui._frame):
     if c is Label and c.text==wanted:found=true
    check(not found,tag+" Continue layout unchanged")
 print("CAMPAIGN_MENU_COUNT_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
