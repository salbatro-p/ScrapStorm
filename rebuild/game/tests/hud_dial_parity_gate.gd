extends SceneTree
const Old=preload("res://fixtures/hud_before_dial_trial.gd")
const New=preload("res://ui/hud.gd")
var old:Node
var now:Node
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);print("CHECK FAIL ",label)
func sample(lang:String,mode:String,power:String,t:float,stage:String)->Dictionary:
 var unlocks:Dictionary={"slow":true,"meteor":true,"thread":true}
 var chapter:=11
 match power:
  "counterpart":chapter=21;unlocks.counterpart=true
  "foldframe":chapter=19;unlocks.foldframe=true
  "inertia":chapter=17;unlocks.inertia=true
  "thread":chapter=11
 return {"chapter":chapter,"chapter_title":"Arc","objective":"Actual test","objective_total":3,"objective_done":2,"unlocks":unlocks,"hp":57.4,"energy":66.5,"camera":mode,"camera_transition":t,"prompt":"تفاعل" if lang=="ar" else "Interact","counterpart_inside":true,"counterpart_state":stage if power=="counterpart" else "idle","counterpart_progress":t,"thread_progress":t if power=="thread" else 0.0,"inertia_pending":t*7.2 if power=="inertia" else 0.0,"foldframe_transition":power=="foldframe" and stage=="recording","foldframe_compact":power=="foldframe" and stage=="ready","foldframe_remaining":t*.28,"cooldowns":{"arc":t,"shield":t,"thread":t,"counterpart":t,"inertia":t,"foldframe":t},"cooldown_max":{"arc":1.0,"shield":1.0,"thread":1.0,"counterpart":1.0,"inertia":1.0,"foldframe":1.0}}
func snapshot(u:Node)->Dictionary:
 var d:Dictionary={}
 for id:String in u._abilities:
  var a:Dictionary=u._abilities[id]
  d[id]=[a.dial.amount,a.dial.ready_color,a.button.disabled,a.button.accessibility_name,a.button.accessibility_description,a.button.tooltip_text,a.caption.text,a.status.text,a.icon.modulate]
 d["camera"]=[u._hud.camera_button.accessibility_name,u._hud.camera_button.tooltip_text,u._hud.camera_progress.visible,u._hud.camera_progress.value]
 d["prompt"]=[u._hud.prompt_button.accessibility_name,u._hud.prompt_button.tooltip_text,u._hud.prompt_button.visible]
 return d
# The ScrapStorm Reforge intentionally changes the five legacy spell captions.
# Every other property (including accessible status, cooldown, disabled and
# dynamic chapter-specific controls) must remain exactly equal to old behavior.
func expected_snapshot(u:Node,lang:String)->Dictionary:
 var data:=snapshot(u)
 var labels:Dictionary={"magnet":["SALVAGE","خردة"],"pulse":["COMPRESS","ضغط"],"shield":["DEFLECT","عزل"],"slow":["JAM","تعطيل"],"meteor":["CASCADE","تتابع"]}
 for id in labels:
  if not data.has(id):continue
  var expected:String=labels[id][1 if lang=="ar" else 0]
  for index in [3,5,6]:data[id][index]=expected
 return data
func run()->void:
 var vp:=SubViewport.new();vp.size=Vector2i(1280,720);root.add_child(vp)
 old=Old.new();now=New.new();vp.add_child(old);vp.add_child(now);await process_frame
 for lang in ["en","ar"]:
  for touch in [true,false]:
   for u:Node in [old,now]:
    u.set_language(lang);u.set_touch_controls(touch);u.show_game()
   for mode in ["fpp","tpp"]:
    for power in ["thread","inertia","foldframe","counterpart"]:
     for stage in ["idle","recording","ready","playing"]:
      for t in [0.0,.001,.1,.55,.95,1.0,1.25]:
       var d:=sample(lang,mode,power,t,stage)
       old.update_hud(d);now.update_hud(d)
       check(expected_snapshot(old,lang)==snapshot(now),lang+" "+str(touch)+" "+mode+" "+power+" "+stage+" "+str(t))
       # Same data repeated must not change semantics.
       old.update_hud(d);now.update_hud(d)
       check(expected_snapshot(old,lang)==snapshot(now),"repeat "+power+" "+str(t))
      await process_frame
 print("HUD_DIAL_PARITY_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails))
 vp.queue_free();await process_frame;quit(1 if fails else 0)
