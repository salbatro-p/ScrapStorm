extends SceneTree
## Independent real completed checkpoint; conflicting choice is an isolated
## second-writer fixture. Discovery must never merge across changing stories.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var n:=0
var bad:Array[String]=[]
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:bad.append(label);printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func frames(k:int)->void:
 for _i in k:await process_frame
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_ORISON_SAVE")
 var hash:=FileAccess.get_sha256(source)
 var old:=Campaign.new()
 check(old.load_at(source) and old.orison_decision=="all_voices","earned completed save")
 check(old.save_at(),"isolated copied checkpoint")
 game=Main.instantiate();root.add_child(game);await frames(4)
 game.hud.action.emit("continue",null);await frames(3)
 check(game.state=="ending_done","real Orison review")
 game.hud.action.emit("expeditions_menu",null);await frames(3)
 game.hud.action.emit("expedition_begin",10);await frames(12)
 check(game.state=="cinematic","real Orison expedition")
 game.hud.action.emit("cinematic_skip",null);await frames(4)
 check(game.state=="play" and game.story_snapshot.orison_decision=="all_voices","live expedition from correct checkpoint")
 var other:=Campaign.new();check(other.load_at(),"separate checkpoint read")
 var snapshot:=other.snapshot();snapshot["orison_decision"]="quiet_interval"
 check(other.restore(snapshot) and other.save_at(),"isolated conflicting writer")
 var foreign_hash:=FileAccess.get_sha256(Campaign.SAVE)
 var previous:int=game.campaign.scrap
 # Directly target the merge path; ordinary physical acquisition is covered
 # separately by the expedition economy/journal routes.
 check(not game._discover_record("echo","10:signal",7),"choice mismatch blocks merge")
 check(FileAccess.get_sha256(Campaign.SAVE)==foreign_hash and game.campaign.scrap==previous,"neither current file nor run currency overwritten")
 check(game.expedition_discoveries==0 and game.expedition_saved_scrap==0,"no counterfeit saved reward")
 game.hud.action.emit("menu",null);await frames(3)
 check(FileAccess.get_sha256(Campaign.SAVE)==foreign_hash and FileAccess.get_sha256(source)==hash,"return leaves current and earned files untouched")
 check(game.campaign.orison_decision=="quiet_interval","return uses current verified choice immediately")
 game.hud.action.emit("continue",null);await frames(3)
 check(game.campaign.orison_decision=="quiet_interval" and game.state=="ending_done","continue loads actual current choice")
 game.hud.action.emit("expeditions_menu",null);await frames(3)
 game.hud.action.emit("expedition_begin",10);await frames(12)
 game.hud.action.emit("cinematic_skip",null);await frames(4)
 check(game.state=="play","second actual expedition")
 for path in [Campaign.SAVE,Campaign.SAVE+".previous"]:
  var f:=FileAccess.open(path,FileAccess.WRITE)
  f.store_string("{ corrupted fixture");f.close()
 var bad_primary:=FileAccess.get_sha256(Campaign.SAVE)
 var bad_previous:=FileAccess.get_sha256(Campaign.SAVE+".previous")
 game.hud.action.emit("menu",null);await frames(3)
 check(game.state=="checkpoint_read_error" and game.hud.screen=="notice" and not game.campaign.has_checkpoint,"unverified return refuses stale story")
 check(FileAccess.get_sha256(Campaign.SAVE)==bad_primary and FileAccess.get_sha256(Campaign.SAVE+".previous")==bad_previous,"corrupt files not rewritten")
 game._system_back();await frames(2)
 check(game.state=="menu" and game.unreadable_checkpoint,"return to title preserves Continue retry")
 game.queue_free();await frames(4);OS.delay_msec(700);await frames(2)
 print("EXPEDITION_ORISON_CHOICE_GUARD ",n-bad.size(),"/",n," failures=",JSON.stringify(bad));quit(1 if bad else 0)
