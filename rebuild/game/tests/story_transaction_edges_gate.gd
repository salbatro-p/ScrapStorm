extends SceneTree
const C=preload("res://gameplay/campaign.gd")
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 n+=1;if not ok:fails.append(l);print("CHECK FAIL ",l)
func write(path:String,bytes_:PackedByteArray)->void:
 var f:=FileAccess.open(path,FileAccess.WRITE);if f==null:check(false,"fixture write "+path);return
 f.store_buffer(bytes_);f.close()
func run()->void:
 var suffixes:=["",".pending",".previous",".previous.pending"]
 for i in range(suffixes.size()):
  var suffix:String=suffixes[i]
  var path:="user://edge-story-%d.json"%i;var c:=C.new();c.restart()
  if suffix!="":
   c.scrap=20;check(c.save_at(path),"valid primary before collision")
   if suffix!=".previous":c.scrap=25;check(c.save_at(path),"valid backup before collision")
  c.progress=int(c.mission().goal);c.elapsed=31.25
  var before:=c._capture_story_transition()
  var primary:=FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
  var previous:=FileAccess.get_sha256(path+".previous") if FileAccess.file_exists(path+".previous") else ""
  var obstacle:=ProjectSettings.globalize_path(path+suffix)
  check(DirAccess.make_dir_absolute(obstacle)==OK,"actual directory obstruction "+suffix)
  check(c.checkpoint_artifacts_present(path),"artifact presence detected")
  check(c.commit_story_step("advance","",path)==C.STORY_STORAGE_ERROR,"writer fails "+suffix)
  check(c._capture_story_transition()==before,"exact rollback "+suffix)
  check((FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "")==primary and (FileAccess.get_sha256(path+".previous") if FileAccess.file_exists(path+".previous") else "")==previous,"previous files unchanged "+suffix)
  check(DirAccess.remove_absolute(obstacle)==OK,"remove fixture collision")
  check(c.commit_story_step("advance","",path)==C.STORY_COMMITTED and c.scrap==int(before.scrap)+12,"retry reward once "+suffix)
 # Actual unreadable-file copies preserve bytes without duplication, including
 # recovery from an incomplete copy when the original is still available.
 var c:=C.new();var p:="user://unreadable-case.json";write(p,"damaged original".to_utf8_buffer())
 var sha:=FileAccess.get_sha256(p);var target:=p+".unreadable-"+sha
 write(target+".partial","incomplete copy".to_utf8_buffer())
 check(c.preserve_unreadable_checkpoint(p),"retry incomplete copy")
 check(FileAccess.get_sha256(p)==sha and FileAccess.get_sha256(target)==sha and not FileAccess.file_exists(target+".partial"),"verified archive and no partial remains")
 check(c.preserve_unreadable_checkpoint(p) and FileAccess.get_sha256(target)==sha,"idempotent copy")
 var q:="user://unreadable-conflict.json";write(q,"original-two".to_utf8_buffer())
 var qsha:=FileAccess.get_sha256(q);var conflict:=q+".unreadable-"+qsha
 write(conflict,"independent unexpected archive".to_utf8_buffer());var wrong:=FileAccess.get_sha256(conflict)
 check(not c.preserve_unreadable_checkpoint(q),"refuse conflicting archive")
 check(FileAccess.get_sha256(q)==qsha and FileAccess.get_sha256(conflict)==wrong,"no conflicting file overwritten")
 var big:="user://unreadable-too-large.json";var data:=PackedByteArray();data.resize(1048577);write(big,data)
 var bigsha:=FileAccess.get_sha256(big)
 check(not c.preserve_unreadable_checkpoint(big),"oversized non-checkpoint rejected")
 check(FileAccess.get_sha256(big)==bigsha and not FileAccess.file_exists(big+".unreadable-"+bigsha),"oversized file not duplicated or changed")
 print("STORY_TRANSACTION_EDGES_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails));quit(1 if fails else 0)
