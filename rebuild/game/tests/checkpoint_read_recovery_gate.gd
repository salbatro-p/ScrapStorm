extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game:Node
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",l)
 if not ok:fails.append(l)
func frames(count:int)->void:
 for i in count:await process_frame
func raw(path:String,content:String)->void:
 var f:=FileAccess.open(path,FileAccess.WRITE)
 if f==null:check(false,"fixture write");return
 f.store_string(content);f.close()
func hashes()->Dictionary:
 var d:Dictionary={}
 for p in [Campaign.SAVE,Campaign.SAVE+".previous",Campaign.SAVE+".pending"]:
  if FileAccess.file_exists(p):d[p]=FileAccess.get_sha256(p)
 return d
func visible_continue()->bool:
 for b:Button in game.hud._buttons:
  if b.get_meta("action_name","")=="continue" and not b.disabled and b.is_visible_in_tree():return true
 return false
func run()->void:
 raw(Campaign.SAVE,"{corrupt-primary")
 raw(Campaign.SAVE+".previous","{invalid-recovery")
 raw(Campaign.SAVE+".pending","{unfinished-transaction")
 var before:=hashes()
 game=Main.instantiate();root.add_child(game);await frames(3)
 check(game.state=="checkpoint_read_error" and game.unreadable_checkpoint and game.hud.screen=="notice","actual corrupt launch shows read error")
 check(hashes()==before and not game.has_loaded,"no overwrite or stale play")
 game.hud.action.emit("checkpoint_read_back",null);await frames(3)
 check(game.state=="menu" and visible_continue(),"title allows retry, not silent new story")
 game.hud.action.emit("continue",null);await frames(3)
 check(game.state=="checkpoint_read_error" and hashes()==before,"repeat failure preserves original files")
 # Recover through an independently valid staged backup, not corrupt data.
 var restored:=Campaign.new();restored.restart();restored.scrap=67
 var valid_path:="user://verified-fixture.json"
 check(restored.save_at(valid_path),"independent valid fixture")
 check(DirAccess.copy_absolute(ProjectSettings.globalize_path(valid_path),ProjectSettings.globalize_path(Campaign.SAVE+".previous"))==OK,"fixture supplies recovered backup")
 game.hud.action.emit("checkpoint_read_back",null);await frames(2)
 game.hud.action.emit("continue",null);await frames(18)
 check(not game.unreadable_checkpoint and game.campaign.scrap==67 and game.state=="chapter","actual Continue reads verified backup")
 check(FileAccess.get_sha256(Campaign.SAVE)==before[Campaign.SAVE],"read never rewrites invalid primary")
 # Test intentional new story after both files become unreadable again.
 game._menu();await frames(3)
 raw(Campaign.SAVE,"{corrupt-old-primary-two")
 raw(Campaign.SAVE+".previous","{corrupt-old-backup-two")
 raw(Campaign.SAVE+".pending","{uncommitted-old-stage-two")
 var bad:=hashes()
 game.hud.action.emit("continue",null);await frames(2)
 check(game.state=="checkpoint_read_error","no stale memory fallback")
 game.hud.action.emit("checkpoint_read_back",null);await frames(2)
 # The actual title presents a confirmation because a prior checkpoint exists.
 check(visible_continue() and game.hud.has_save,"existing artifact gates new story")
 game.hud.action.emit("new_game",null);await frames(20)
 check(not game.unreadable_checkpoint and game.campaign.chapter==0 and game.campaign.scrap==0 and game.state in ["chapter","cinematic"],"confirmed new story only after preservation")
 for p in bad:
  var archive:String=p+".unreadable-"+str(bad[p])
  check(FileAccess.file_exists(archive) and FileAccess.get_sha256(archive)==bad[p],"exact local unreadable archive "+p.get_file())
 var fresh:=Campaign.new();check(fresh.load_at() and fresh.chapter==0 and fresh.scrap==0,"new primary verified")
 print("CHECKPOINT_READ_RECOVERY_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails))
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 if is_instance_valid(game.fx):
  for item in game.fx.audio_voices:
   if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 game._menu();await frames(12);await create_timer(.25).timeout
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
