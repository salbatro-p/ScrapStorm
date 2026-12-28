extends SceneTree
const C=preload("res://gameplay/campaign.gd")
const Records=preload("res://gameplay/field_record_catalog.gd")
const Main=preload("res://main.gd")
const Anchor=preload("res://world/inertia_anchor_system.gd")
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func fixture(chapter:int,alt:bool,final_choice:String="",has_save:bool=true)->Dictionary:
 var fields:Dictionary={}
 for row:Dictionary in Records.RECORDS:fields[row.id]=true
 return {"version":1,"chapter":chapter,"ending":("wait" if alt else "awaken") if chapter>=10 else "","afterlight_decision":("preserve" if alt else "transmit") if chapter>=12 else "","harbor_decision":("reserve" if alt else "blueprints") if chapter>=14 else "","meridian_decision":("shelter" if alt else "broadcast") if chapter>=16 else "","cinder_decision":("reserve_motion" if alt else "cadence") if chapter>=18 else "","foundry_decision":("keep_templates" if alt else "share_forms") if chapter>=20 else "","orison_decision":final_choice,"field_records":fields,"has_checkpoint":has_save,"upgrades":{},"scrap":100}
func run()->void:
 var unlocks:=[10,12,14,16,18,20]
 var keys:=[["ECHO THREAD","خيط الصدى"],["LATTICE FORGE","نسج الشبكة"],["PRISM LINK","رابط المنشور"],["INERTIA ANCHOR","مرساة القصور"],["FOLDFRAME","الهيكل المطوي"],["COUNTERPART","النظير"]]
 check(Main.COST.inertia==14.0 and Anchor.DEFAULT_HOLD==8.0,"base text reflects actual implementation")
 for ch in range(22):
  for alt in [false,true]:
   var c:=C.new();var f:=fixture(ch,alt)
   check(c.restore(f),"valid pre-final chapter "+str(ch))
   check(c.afterword_count()==0 and c.synthesis_record().is_empty(),"injected afterword flags cannot leak "+str(ch))
   for row:Dictionary in Records.afterwords():check(not c.field_records.has(row.id),"unauthorized afterword sanitized "+str(ch))
   for lang in ["en","ar"]:
    c.language=lang;var before:=c.snapshot()
    var archive:=c.archive_entries(Main.ECHOES)
    var relics:Array=archive.filter(func(r):return r.category=="relic")
    var count:=0
    for i in range(keys.size()):
     if ch>=unlocks[i]:count+=1
     var title:String=keys[i][1 if lang=="ar" else 0]
     check(relics.filter(func(r):return r.title==title).size()==int(ch>=unlocks[i]),"exact unique relic and no early power "+str(ch)+"/"+title)
    check(relics.size()==count,"all six added powers represented as unlocked")
    check(not archive.any(func(r):return r.get("id","")=="afterword_synthesis"),"no early final answer")
    check(c.snapshot()==before,"archive read-only")
   if ch<21:
    var invalid:=f.duplicate(true);invalid.orison_decision="all_voices";var before:=c.snapshot()
    check(not c.restore(invalid) and c.snapshot()==before,"reject corrupted premature ending")
 # Exhaustive all possible earned afterword subsets, both choices.
 var words:=Records.afterwords()
 for decision in ["all_voices","quiet_interval"]:
  for mask in range(2048):
   var f:=fixture(21,decision=="quiet_interval",decision)
   for i in range(words.size()):
    if not (mask&(1<<i)):f.field_records.erase(words[i].id)
   var c:=C.new();check(c.restore(f),"valid completion subset")
   var expected:=0
   for i in range(11):expected+=int(bool(mask&(1<<i)))
   check(c.afterword_count()==expected,"only actual earned flags counted")
   check(c.synthesis_record().is_empty()==(mask!=2047),"reveal exactly after all eleven")
   check(c.epilogue_complete()==(mask==2047),"complete exactly after all eleven")
  var bad:=fixture(21,false,decision,false);var c:=C.new()
  check(c.restore(bad) and not c.epilogue_available() and c.synthesis_record().is_empty(),"no checkpoint no answer")
 print("ARCHIVE_RELIC_PROGRESSION_GATE ",n-fails.size(),"/",n," failures=",fails);quit(0 if fails.is_empty() else 1)
