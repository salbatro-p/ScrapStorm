extends SceneTree
const HUD=preload("res://ui/hud.gd")
var n:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails.append(label)
func run()->void:
 var version:=str(ProjectSettings.get_setting("application/config/version",""))
 check(version=="22.41-blackout-qa","actual project version")
 var preset:=ConfigFile.new()
 check(preset.load("res://export_presets.cfg")==OK and preset.get_value("preset.0.options","version/code")==81 and preset.get_value("preset.0.options","version/name")==version,"matching Android package version")
 check(preset.get_value("preset.0.options","package/unique_name")=="com.scrapstorm.reforge.blackoutqa","side-by-side package preserves previous app")
 var vp:=SubViewport.new();vp.size=Vector2i(720,405);root.add_child(vp);var ui:=HUD.new();vp.add_child(ui);await process_frame
 for lang in ["en","ar"]:
  ui.set_language(lang)
  for save in [true,false]:
   ui.show_menu(save);await process_frame
   var found:=false
   for l:Label in ui.find_children("*","Label",true,false):
    if l.is_visible_in_tree() and l.text.contains("22.41"):found=true
   check(found,"actual visible version "+lang+" "+str(save))
 print("BUILD_IDENTITY_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails))
 vp.queue_free();await process_frame;quit(1 if fails else 0)
