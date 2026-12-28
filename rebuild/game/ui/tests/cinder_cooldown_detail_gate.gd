extends "res://ui/tests/ui_gate.gd"
## Visual mesh optimization must never change actual action enablement or
## cooldown quantities, including an armed Anchor's CANCEL exception.
func _run()->void:
 vp=SubViewport.new();vp.size=Vector2i(1280,720);vp.gui_disable_input=false;vp.handle_input_locally=true;root.add_child(vp)
 witness=InputWitness.new();vp.add_child(witness);ui=Hud.new();vp.add_child(ui)
 ui.action.connect(func(n:String,v:Variant):action_log.append([n,v]));await process_frame
 for size:Vector2i in [Vector2i(720,405),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2340,1080)]:
  for lang in ["en","ar"]:
   for touch in [false,true]:
    for quality in ["performance","balanced","quality"]:
     vp.size=size;await process_frame;ui.set_touch_controls(touch);ui.set_runtime_preferences({"language":lang,"graphics":quality});ui.show_game()
     ui.update_hud({"unlocks":{"slow":true,"meteor":true,"thread":true,"inertia":true},"lamp_available":false,"inertia_pending":0.0})
     var tag:="%s/%s/%s/%s"%[size,lang,touch,quality]
     for n in [0.0,.25,.98]:
      var d:Dictionary={}
      for id in ui._abilities:d[id]={"remaining":n*4.0,"max":4.0}
      ui.update_hud({"cooldowns":d})
      for id in ui._abilities:
       var v:Dictionary=ui._abilities[id];var dial=v.dial;var b:Button=v.button;var status:Label=v.status
       check(is_equal_approx(dial.amount,n),tag+" exact real dial fraction "+id)
       check(b.disabled==(n>0.0),tag+" actual button enable "+id)
       check(dial.compact_render==(quality=="performance"),tag+" quality/dial profile "+id)
       if quality=="performance":
        check(dial.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,tag+" mipmapped compact dial "+id)
       else:
        check(dial.texture_filter!=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,tag+" quality retains existing vector profile "+id)
       var ready_caption:String=("READY" if lang=="en" else "جاهز") if touch else str(Hud.DESKTOP_KEYS.get(id,"—"))
       check(status.text==ready_caption if n<=0.0 else status.text.ends_with("s"),tag+" existing localized or keyboard ready display "+id)
     ui.update_hud({"cooldowns":{"inertia":{"remaining":0.0,"max":.9}},"inertia_pending":3.6})
     var anchor:Dictionary=ui._abilities["inertia"]
     check(is_equal_approx(anchor.dial.amount,.5) and not anchor.button.disabled,tag+" actual armed Anchor cancel ready")
     check(anchor.status.text==("CANCEL" if lang=="en" else "إلغاء"),tag+" actual localized cancel")
     action_log.clear();await _tap("inertia");check(action_log==[["inertia",null]],tag+" real cancel tap")
 print("CINDER_COOLDOWN_DETAIL_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 vp.queue_free();await process_frame;quit(1 if not failures.is_empty() else 0)
