extends SceneTree
const Campaign=preload("res://gameplay/campaign.gd")
const Catalog=preload("res://gameplay/field_record_catalog.gd")
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);print("CHECK FAIL ",label)
func data_for(ch:int,completed_arc:bool)->Dictionary:
 var d={"version":1,"chapter":ch,"has_checkpoint":true,"upgrades":{"armor":1},"scrap":124,"echoes":{"0:signal":true},"language":"ar","difficulty":2,"camera":"tpp","graphics":"performance"}
 if ch>=Campaign.AFTERLIGHT_FIRST or (completed_arc and ch==Campaign.BASE_LAST_CHAPTER):d.ending="awaken"
 if ch>=Campaign.HARBOR_FIRST or (completed_arc and ch==Campaign.AFTERLIGHT_LAST):d.afterlight_decision="transmit"
 if ch>=Campaign.MERIDIAN_FIRST or (completed_arc and ch==Campaign.HARBOR_LAST):d.harbor_decision="blueprints"
 if ch>=Campaign.CINDER_FIRST or (completed_arc and ch==Campaign.MERIDIAN_LAST):d.meridian_decision="broadcast"
 if ch>=Campaign.FOUNDRY_FIRST or (completed_arc and ch==Campaign.CINDER_LAST):d.cinder_decision="cadence"
 if ch>=Campaign.ORISON_FIRST or (completed_arc and ch==Campaign.FOUNDRY_LAST):d.foundry_decision="keep_templates"
 if completed_arc and ch==Campaign.ORISON_LAST:d.orison_decision="all_voices"
 return d
func cases()->Array[Dictionary]:
 return [
  {"op":"advance","chapter":0,"decision":"","expect_chapter":1,"scrap_delta":12},
  {"op":"ending","chapter":Campaign.BASE_LAST_CHAPTER,"decision":"wait","field":"ending"},
  {"op":"archive_decision","chapter":Campaign.AFTERLIGHT_LAST,"decision":"preserve","field":"afterlight_decision"},
  {"op":"harbor_decision","chapter":Campaign.HARBOR_LAST,"decision":"reserve","field":"harbor_decision"},
  {"op":"meridian_decision","chapter":Campaign.MERIDIAN_LAST,"decision":"shelter","field":"meridian_decision"},
  {"op":"cinder_decision","chapter":Campaign.CINDER_LAST,"decision":"reserve_motion","field":"cinder_decision"},
  {"op":"foundry_decision","chapter":Campaign.FOUNDRY_LAST,"decision":"share_forms","field":"foundry_decision","scrap_delta":35},
  {"op":"orison_decision","chapter":Campaign.ORISON_LAST,"decision":"quiet_interval","field":"orison_decision"},
  {"op":"afterlight_begin","chapter":Campaign.BASE_LAST_CHAPTER,"decision":"","begin":true,"expect_chapter":Campaign.AFTERLIGHT_FIRST},
  {"op":"harbor_begin","chapter":Campaign.AFTERLIGHT_LAST,"decision":"","begin":true,"expect_chapter":Campaign.HARBOR_FIRST},
  {"op":"meridian_begin","chapter":Campaign.HARBOR_LAST,"decision":"","begin":true,"expect_chapter":Campaign.MERIDIAN_FIRST},
  {"op":"cinder_begin","chapter":Campaign.MERIDIAN_LAST,"decision":"","begin":true,"expect_chapter":Campaign.CINDER_FIRST},
  {"op":"foundry_begin","chapter":Campaign.CINDER_LAST,"decision":"","begin":true,"expect_chapter":Campaign.FOUNDRY_FIRST},
  {"op":"orison_begin","chapter":Campaign.FOUNDRY_LAST,"decision":"","begin":true,"expect_chapter":Campaign.ORISON_FIRST},
  {"op":"restart","chapter":Campaign.ORISON_LAST,"decision":"","begin":true,"expect_chapter":0,"scrap_delta":-124}
 ]
func run()->void:
 for i in cases().size():
  var row:Dictionary=cases()[i];var op:String=row.op
  var c:=Campaign.new();check(c.restore(data_for(row.chapter,bool(row.get("begin",false)))),"valid "+op+" fixture")
  if row.chapter>=int(Catalog.RECORDS[0].chapter):c.field_records[Catalog.RECORDS[0].id]=true
  c.scrap=100
  var path:="user://txn-story-case-%02d.json"%i
  check(c.save_at(path),"first verified fixture "+op)
  c.scrap=124;check(c.save_at(path),"second verified fixture "+op)
  c.progress=int(c.mission().goal);c.elapsed=42.75
  var before:=c._capture_story_transition();var original:=c.snapshot()
  var sha:=FileAccess.get_sha256(path);var previous:=FileAccess.get_sha256(path+".previous")
  var collision:=ProjectSettings.globalize_path(path+".pending")
  check(not FileAccess.file_exists(path+".pending") and not DirAccess.dir_exists_absolute(collision),"staged fixture available "+op)
  check(DirAccess.make_dir_absolute(collision)==OK,"actual storage collision "+op)
  check(c.commit_story_step(op,row.decision,path)==Campaign.STORY_STORAGE_ERROR,"actual writer rejects "+op)
  check(c._capture_story_transition()==before and c.snapshot()==original,"exact live rollback "+op)
  check(FileAccess.get_sha256(path)==sha and FileAccess.get_sha256(path+".previous")==previous,"primary and backup unchanged "+op)
  check(DirAccess.remove_absolute(collision)==OK,"remove only test collision "+op)
  check(c.commit_story_step(op,row.decision,path)==Campaign.STORY_COMMITTED,"retry commits "+op)
  check(c.chapter==int(row.get("expect_chapter",row.chapter)),"expected chapter "+op)
  check(c.scrap==124+int(row.get("scrap_delta",0)),"no reward duplication "+op)
  if row.has("field"):check(c.get(row.field)==row.decision,"expected stored decision "+op)
  if op=="restart":check(c.upgrades.is_empty() and c.echoes.is_empty() and c.field_records.is_empty() and c.ending.is_empty(),"restart only clears after commit")
  var fresh:=Campaign.new();check(fresh.load_at(path) and fresh.snapshot()==c.snapshot(),"actual independent reload "+op)
  if op!="restart":
   var now_sha:=FileAccess.get_sha256(path)
   check(c.commit_story_step(op,row.decision,path)==Campaign.STORY_INVALID,"duplicate action rejected "+op)
   check(FileAccess.get_sha256(path)==now_sha,"duplicate cannot rewrite "+op)
 var c:=Campaign.new();c.restart()
 var original:=c._capture_story_transition()
 check(c.commit_story_step("unknown","", "user://never-created-txn.json")==Campaign.STORY_INVALID,"unknown action rejected")
 check(c.commit_story_step("advance","", "user://never-created-txn.json")==Campaign.STORY_INVALID,"unearned advance rejected")
 check(c._capture_story_transition()==original and not FileAccess.file_exists("user://never-created-txn.json"),"invalid actions have no persistence side effect")
 print("STORY_TRANSACTION_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails))
 quit(1 if fails else 0)
