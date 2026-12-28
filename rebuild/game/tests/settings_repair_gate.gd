extends SceneTree
const C=preload("res://gameplay/campaign.gd")
var n:=0
var bad:Array[String]=[]
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:bad.append(label);printerr("FAIL ",label)
func write(path:String,body:String)->void:
 var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string(body);f.close()
func _initialize()->void:
 var c:=C.new()
 check(c.save_settings(),"initial default saved")
 check(c.commit_setting("sensitivity","high")==C.SETTING_CHANGED,"new valid field stored")
 var backup:=FileAccess.get_sha256(C.SETTINGS+".previous")
 var primary:=FileAccess.get_sha256(C.SETTINGS)
 check(c.commit_setting("sensitivity","high")==C.SETTING_UNCHANGED,"unchanged successful no-op")
 check(primary==FileAccess.get_sha256(C.SETTINGS) and backup==FileAccess.get_sha256(C.SETTINGS+".previous"),"no redundant writes")
 write(C.SETTINGS,"{ damaged fixture")
 var restored:=C.new()
 check(restored.load_settings() and restored.sensitivity=="normal" and restored.settings_dirty,"valid fallback marked repair pending")
 var bad_primary:=FileAccess.get_sha256(C.SETTINGS)
 var dir:=ProjectSettings.globalize_path(C.SETTINGS+".pending")
 check(DirAccess.make_dir_absolute(dir)==OK,"actual repair blocked")
 check(restored.commit_setting("sensitivity","normal")==C.SETTING_STORAGE_ERROR and restored.settings_dirty,"same-value repair failure explicit")
 check(FileAccess.get_sha256(C.SETTINGS)==bad_primary and FileAccess.get_sha256(C.SETTINGS+".previous")==backup,"damaged primary and valid fallback untouched on failed repair")
 check(DirAccess.remove_absolute(dir)==OK,"release obstruction")
 check(restored.commit_setting("sensitivity","normal")==C.SETTING_UNCHANGED and not restored.settings_dirty,"same-value repairs disk without new runtime profile")
 var disk:=C.new();check(disk.load_settings() and disk.sensitivity=="normal" and not disk.settings_dirty,"verified repaired primary")
 check(FileAccess.get_sha256(C.SETTINGS+".previous")==backup,"repair does not replace last valid fallback")
 write(C.SETTINGS,"bad primary");write(C.SETTINGS+".previous","bad previous")
 disk=C.new()
 check(not disk.load_settings() and disk.settings_dirty,"both invalid marked repair pending")
 check(disk.commit_setting("language","ar")==C.SETTING_CHANGED,"new explicit selection repairs settings")
 var final:=C.new();check(final.load_settings() and final.language=="ar" and not final.settings_dirty,"repaired explicit language persisted")
 print("SETTINGS_REPAIR_GATE ",n-bad.size(),"/",n," failures=",JSON.stringify(bad));quit(1 if bad else 0)
