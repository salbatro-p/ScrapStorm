extends SceneTree
const World=preload("res://world/world.gd")
const Signs=preload("res://world/world_sign_catalog.gd")
const Main=preload("res://main.tscn")
var n:=0
var bad:Array[String]=[]
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:bad.append(label);printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func frames(k:int)->void:
 for _i in k:await process_frame
func signs(world:Node)->Array[Label3D]:
 var result:Array[Label3D]=[]
 for l:Label3D in world.find_children("*","Label3D",true,false):
  if l.has_meta("sign_size_m"):result.append(l)
 return result
func signature(l:Label3D)->Array:
 return [l.get_instance_id(),str(l.transform),l.visibility_range_end,l.visibility_range_end_margin,l.double_sided]
func run()->void:
 var world:=World.new();root.add_child(world);await frames(2)
 world.graphics_profile="performance"
 var rows:Array[Dictionary]=[]
 var original_total:=0;var translated:=0;var kept:=0;var min_scale:=1.0
 for sector in 11:
  world.world_language="en";world.build_sector(sector);await frames(2)
  var all:=signs(world);original_total+=all.size()
  var originals:Dictionary={}
  if sector==0:
   var title:Label3D=null;var lock:Label3D=null
   for l in all:
    if l.text=="FOUNDRY / 01":title=l
    if l.text=="LOCK  0 1":lock=l
   check(title!=null and lock!=null and absf(title.position.x-lock.position.x)>=3.5,"Iron title and lock plaque separated")
  if sector==2:
   var label:Label3D=null
   for l in all:
    if l.text=="DORMANCY  / 03":label=l
   check(label!=null and label.position.z>-30.0,"Frost sign in front of existing ring")
  for l in all:
   check(l.has_meta("sign_original"),"registered sign in sector "+str(sector))
   if not l.has_meta("sign_original"):continue
   var policy:String=l.get_meta("sign_policy")
   check(policy!="unclassified","classified "+l.text)
   originals[l.get_instance_id()]={"original":l.text,"signature":signature(l),"pixel":l.pixel_size,"policy":policy}
  world.set_static_sign_language("ar");await frames(2)
  check(signs(world).size()==all.size(),"same number of signs "+str(sector))
  for l in all:
   if not originals.has(l.get_instance_id()):continue
   var prior:Dictionary=originals[l.get_instance_id()]
   check(signature(l)==prior.signature,"same node transform/cull "+prior.original)
   var expected:=Signs.describe(str(prior.original))
   if expected.policy=="translated":
    translated+=1
    check(l.text==str(expected.text) and l.font==Signs.ARABIC_FONT and l.text_direction==TextServer.DIRECTION_RTL,"Arabic actual text/shape "+prior.original)
    var width:float=l.font.get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.font_size).x*l.pixel_size
    var base:float=float(l.get_meta("sign_base_width"))*float(l.get_meta("sign_base_pixel_size"))
    check(width<=base+.005,"fits original physical width "+prior.original)
    var ratio:float=l.pixel_size/float(prior.pixel);min_scale=minf(min_scale,ratio)
    check(ratio>=.72,"legible scale "+prior.original+" "+str(ratio))
   else:
    kept+=1
    check(l.text==prior.original,"deliberate technical or bilingual sign preserved "+prior.original)
    if expected.policy=="paired_arabic":check(l.font==Signs.ARABIC_FONT and l.text_direction==TextServer.DIRECTION_RTL,"paired Arabic shaped")
  world.set_static_sign_language("en");await frames(2)
  for l in all:
   if originals.has(l.get_instance_id()):
    var prior:Dictionary=originals[l.get_instance_id()]
    check(l.text==prior.original and signature(l)==prior.signature and absf(l.pixel_size-float(prior.pixel))<.00001,"exact English return "+prior.original)
  rows.append({"sector":sector,"signs":all.size()})
 check(original_total==112 and translated+kept==112,"actual exhaustive 112 sign inventory")
 var restored_count:=0
 for sector in 11:
  world.world_language="ar";world.build_sector(sector,true,true,true,true,sector==10);await frames(2)
  var actual:=signs(world);restored_count+=actual.size()
  for l in actual:
   var original:String=l.get_meta("sign_original","")
   var entry:=Signs.describe(original)
   check(entry.policy!="unclassified","restored sector classified "+str(sector)+"/"+original)
   var expected:String=entry.text if entry.policy=="translated" else original
   check(l.text==expected,"actual restored sector Arabic text "+original)
  world.set_static_sign_language("en");await frames(2)
  for l in actual:check(l.text==l.get_meta("sign_original"),"restored sector English "+str(l.text))
 check(restored_count>0,"all restored world variants inspected")
 world.queue_free();await frames(3)
 # Real Main initialization reads initial language and live settings switch
 # updates the existing level, rather than replacing its world/sign objects.
 var game=Main.instantiate();root.add_child(game);await frames(3)
 game.campaign.restore({"version":1,"chapter":14,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","has_checkpoint":true,"upgrades":{},"graphics":"performance","language":"ar"})
 game._start_chapter()
 for i in 1500:
  if game.state=="chapter":break
  await process_frame
 check(game.state=="chapter" and game.world.world_language=="ar","real fresh Arabic sector")
 var witness:Label3D=null
 for l in signs(game.world):
  if l.get_meta("sign_original","")=="MERIDIAN ARCHIVE  /  08":witness=l
 check(witness!=null and witness.text=="أرشيف الزوال / ٠٨","real Meridian sign Arabic at load")
 var world_id:int=game.world.get_instance_id()
 var label_id:int=witness.get_instance_id()
 game.hud.action.emit("chapter_begin",null);await frames(3)
 game.hud.action.emit("pause",null);game.hud.action.emit("settings",null);game.hud.action.emit("language","en");await frames(3)
 check(witness.text=="MERIDIAN ARCHIVE  /  08" and witness.get_instance_id()==label_id and game.world.get_instance_id()==world_id,"live English on same actual world")
 game.hud.action.emit("language","ar");await frames(3)
 check(witness.text=="أرشيف الزوال / ٠٨" and game.world.get_instance_id()==world_id,"live Arabic on same sign")
 game.queue_free();await frames(4);OS.delay_msec(600);await frames(2)
 print("WORLD_SIGN_LOCALIZATION_GATE ",n-bad.size(),"/",n," translated=",translated," preserved=",kept," restored-context-signs=",restored_count," min_scale=",min_scale," inventory=",JSON.stringify(rows)," failures=",JSON.stringify(bad));quit(1 if bad else 0)
