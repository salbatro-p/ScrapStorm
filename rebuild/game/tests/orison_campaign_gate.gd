extends SceneTree
const Campaign=preload("res://gameplay/campaign.gd")
var n:=0;var fail:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(v:bool,label:String)->void:n+=1;print("CHECK ","PASS " if v else "FAIL ",label);if not v:fail.append(label)
func run()->void:
 for foundry in ["share_forms","keep_templates"]:
  var c:=Campaign.new();c.restart()
  # Explicit fixture of a historical v1 save, no user save read or modified.
  var data:=c.snapshot();data.erase("orison_decision");data.chapter=19;data.ending="awaken";data.afterlight_decision="transmit";data.harbor_decision="blueprints";data.meridian_decision="broadcast";data.cinder_decision="cadence";data.foundry_decision=foundry;data.scrap=173
  check(c.restore(data),"old v1 chapter 20 restore "+foundry)
  check(c.scrap==173 and c.foundry_decision==foundry and c.orison_decision=="","all original fields preserved")
  check(not c.record("boss") and not c.advance(),"cannot replay historical decision or skip arc")
  check(c.begin_orison() and c.chapter==20 and c.progress==0,"explicit begin Orison")
  check(not c.begin_orison() and not c.choose_orison("all_voices"),"no repeated begin or early decision")
  check(c.record("counterpart") and c.record("counterpart") and c.record("counterpart") and not c.record("counterpart"),"three independent progress units exactly")
  check(c.advance() and c.chapter==21 and c.progress==0,"chapter 22 unlock")
  var cp:=c.snapshot();var reload:=Campaign.new();check(reload.restore(cp) and reload.foundry_decision==foundry and reload.chapter==21,"successor save retains past choices")
  check(not c.choose_orison("quiet_interval") and c.record("boss"),"final decision requires boss completion")
  check(c.choose_orison("quiet_interval") and not c.choose_orison("all_voices") and c.scrap==173,"one decision with no fabricated economy")
  check(reload.restore(c.snapshot()) and reload.orison_decision=="quiet_interval","new decision survives restore")
  var bad:=c.snapshot();bad.foundry_decision="";check(not reload.restore(bad),"reject missing prior decision")
  bad=c.snapshot();bad.chapter=20;check(not reload.restore(bad),"reject early Orison decision")
  bad=c.snapshot();bad.chapter=19;check(not reload.restore(bad),"reject future Orison decision in old checkpoint")
  c.restart();check(c.orison_decision=="" and c.chapter==0,"new game reset")
 print("ORISON_CAMPAIGN ",n-fail.size(),"/",n," failures=",JSON.stringify(fail));quit(1 if fail else 0)
