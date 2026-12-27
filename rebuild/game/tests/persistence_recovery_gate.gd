extends SceneTree
const Campaign=preload("res://gameplay/campaign.gd")
var checks:=0
var fails:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func write(path:String,body:String)->void:
 var f:=FileAccess.open(path,FileAccess.WRITE)
 f.store_string(body);f.flush();f.close()
func _initialize()->void:
 var c=Campaign.new()
 var s:="user://recovery-settings.json"
 var p:="user://recovery-checkpoint.json"
 c.language="ar";c.camera_mode="fpp";c.volume=50;c.graphics="quality"
 check(c.save_settings(s),"first settings commit")
 c.camera_mode="tpp";c.graphics="performance";c.volume=100
 check(c.save_settings(s),"second settings commit")
 var restored=Campaign.new()
 check(restored.load_settings(s) and restored.camera_mode=="tpp" and restored.volume==100,"newest settings from disk")
 write(s,"{ truncated")
 check(restored.load_settings(s) and restored.camera_mode=="fpp" and restored.graphics=="quality" and restored.volume==50,"corrupt settings preserves last verified backup")
 write(s,JSON.stringify({"version":1,"camera":"invalid"}))
 check(restored.load_settings(s) and restored.camera_mode=="fpp","invalid camera returns FPP")
 c.restart();c.scrap=202
 check(c.save_at(p),"initial checkpoint")
 c.scrap=275
 check(c.save_at(p),"second checkpoint")
 write(p,"corrupt")
 check(restored.load_at(p) and restored.scrap==202,"existing backup remains recoverable")
 c.scrap=333
 check(c.save_at(p),"replace corrupt primary")
 check(restored.load_at(p) and restored.scrap==333,"replacement loads")
 write(p,"corrupt again")
 check(restored.load_at(p) and restored.scrap==202,"backup not overwritten by corrupt primary")
 check(not c.save_at("user://missing-directory/checkpoint.json"),"explicit failed write")
 check(restored.load_at(p) and restored.scrap==202,"failed unrelated write leaves last valid save")
 var protected:="user://protected-checkpoint.json"
 c.scrap=1;check(c.save_at(protected),"protected first commit")
 c.scrap=2;check(c.save_at(protected),"protected second commit")
 var previous_hash:=FileAccess.get_sha256(protected+".previous")
 var current_hash:=FileAccess.get_sha256(protected)
 check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(protected+".previous.pending"))==OK,"injected backup stage failure")
 c.scrap=3
 check(not c.save_at(protected),"failed backup stage aborts commit")
 check(FileAccess.get_sha256(protected)==current_hash and FileAccess.get_sha256(protected+".previous")==previous_hash,"both valid records preserved after failed stage")
 print("PERSISTENCE_RECOVERY_GATE %d/%d"%[checks-fails,checks])
 quit(1 if fails else 0)
