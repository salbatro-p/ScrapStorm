extends SceneTree
const Campaign=preload("res://gameplay/campaign.gd")
var checks:=0
var failures:=0
func check(x:bool,label:String)->void:
 checks+=1
 if not x: failures+=1;push_error("FAIL "+label)
func _initialize()->void:
 var c=Campaign.new()
 check(not c.has_checkpoint,"fresh state")
 check(Campaign.BASE_LAST_CHAPTER==9 and Campaign.AFTERLIGHT_FIRST==10 and Campaign.AFTERLIGHT_LAST==11 and Campaign.HARBOR_FIRST==12 and Campaign.HARBOR_LAST==13 and Campaign.MERIDIAN_FIRST==14 and Campaign.MERIDIAN_LAST==15 and Campaign.CHAPTERS.size()==16,"unchanged original ten plus three two-chapter arcs")
 c.restart()
 check(c.has_checkpoint,"new game available")
 check(not c.advance(),"cannot skip mission")
 for i in range(10):
  check(c.chapter==i,"chapter index "+str(i))
  var m:Dictionary=c.mission()
  check(m.sector>=0 and m.sector<5,"valid sector")
  check(not c.record("invalid",50),"invalid event rejected")
  check(not c.record(m.task,0),"no zero progress")
  for j in range(int(m.goal)):
   check(c.record(m.task),"correct progression")
  check(c.ready_to_advance(),"completion achieved")
  check(not c.record(m.task,100),"no progress overflow")
  if i<9:check(c.advance(),"advance")
  else:check(not c.advance(),"final requires explicit choice")
 check(c.chapter==9,"last chapter stable")
 for choice in ["blueprints","reserve"]:
  check(c.restore({"version":1,"chapter":13,"ending":"wait","afterlight_decision":"preserve","harbor_decision":choice,"upgrades":{"armor":2},"has_checkpoint":true}),"old Harbor save migrates")
  check(c.begin_meridian() and c.chapter==14 and c.upgrades.armor==2,"real IV migration")
  check(not c.advance() and not c.record("boss") and not c.choose_meridian("broadcast"),"wrong task and early choice rejected")
  check(c.record("prism") and c.advance() and c.chapter==15,"Prism receiver required before boss")
  check(not c.choose_meridian("broadcast") and not c.advance(),"boss must resolve before final choice")
  check(c.record("boss") and not c.advance(),"Meridian has explicit ending")
  var ending:="broadcast" if choice=="blueprints" else "shelter"
  check(c.choose_meridian(ending) and not c.choose_meridian(ending),"fourth choice is unique")
  check(c.ending=="wait" and c.afterlight_decision=="preserve" and c.harbor_decision==choice and c.meridian_decision==ending,"all choices remain independent")
 check(not c.restore({"version":1,"chapter":14,"ending":"wait","afterlight_decision":"preserve","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{}}),"premature final decision save rejected")
 check(not c.restore({"version":1,"chapter":15,"ending":"wait","afterlight_decision":"preserve","upgrades":{}}),"requires Harbor choice")
 c.restart();c.add_scrap(100)
 check(c.buy("armor") and c.upgrades.armor==1 and c.scrap==82,"purchase uses real cost")
 check(c.buy("armor") and c.upgrades.armor==2 and c.scrap==46,"escalating cost")
 check(not c.buy("armor") and c.scrap==46,"insufficient funds")
 check(not c.buy("unknown") and c.scrap==46,"unknown upgrade")
 check(c.buy("chronometer") and c.upgrades.chronometer==1 and c.scrap==18,"unlock slow")
 check(not c.buy("chronometer"),"single unlock limit")
 c.language="ar";c.camera_mode="fpp";c.difficulty=2
 var path:="user://test-campaign.json";var settings:="user://test-settings.json"
 check(c.save_at(path),"save")
 var restored=Campaign.new()
 check(restored.load_at(path),"reload save")
 check(restored.scrap==18 and restored.language=="ar" and restored.upgrades.armor==2,"save fields")
 check(c.save_settings(settings),"settings save")
 check(restored.load_settings(settings) and restored.camera_mode=="fpp","settings reload")
 c.add_scrap(3);check(c.save_at(path),"atomic replace")
 var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string("bad json");f.close()
 check(restored.load_at(path) and restored.scrap==18,"corrupt primary fallback")
 check(not restored.restore({"version":1,"chapter":555,"upgrades":{}}),"bad chapter reject")
 check(not restored.restore({"version":1,"chapter":0}),"missing upgrades rejected")
 check(not restored.restore({"version":1,"chapter":[0],"upgrades":{}}),"non-numeric chapter rejected")
 check(restored.restore({"version":1,"chapter":0,"upgrades":{"armor":{"bad":3}},"scrap":{},"has_checkpoint":true}),"malformed optional data safely normalized")
 check(restored.scrap==0 and restored.upgrades.armor==0,"safe normalization")
 c.restart();c.add_scrap(100);check(c.discover_echo("0:signal") and not c.discover_echo("0:signal") and c.scrap==107,"unique lore reward")
 check(c.buy("battery") and c.upgrades.battery==1,"battery purchase")
 c.graphics="performance";c.sensitivity="high";c.volume=50;c.haptics=false
 check(c.save_settings(settings),"runtime options saved")
 check(restored.load_settings(settings) and restored.graphics=="performance" and restored.sensitivity=="high" and restored.volume==50 and not restored.haptics,"runtime options restore")
 for file in [path,path+".previous",settings]:
  if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
 print("CAMPAIGN_GATE ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
