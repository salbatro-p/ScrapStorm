extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game:Node
var checks:=0
var fails:Array[String]=[]
var pending_path:String
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l)
 if not ok:fails.append(l)
func frames(n:int)->void:
 for i in n:await process_frame
func obstruction()->bool:
 pending_path=ProjectSettings.globalize_path(Campaign.SAVE+".pending")
 if FileAccess.file_exists(Campaign.SAVE+".pending") or DirAccess.dir_exists_absolute(pending_path):return false
 return DirAccess.make_dir_absolute(pending_path)==OK
func remove_obstruction()->void:
 check(DirAccess.remove_absolute(pending_path)==OK,"remove only fixture-created pending directory")
func saved_hashes()->Array[String]:
 return [FileAccess.get_sha256(Campaign.SAVE),FileAccess.get_sha256(Campaign.SAVE+".previous")]
func prepare_fixture(d:Dictionary)->void:
 check(game.campaign.restore(d),"isolated story fixture")
 check(game.campaign.save_at(),"primary checkpoint")
 check(game.campaign.save_at(),"recovery checkpoint")
func notice(expected_origin:String,prior:Dictionary,hashes:Array[String])->void:
 check(game.state=="checkpoint_error" and game.hud.screen=="notice" and game.checkpoint_error_origin==expected_origin,"actual localized blocking notice "+expected_origin)
 check(game.campaign._capture_story_transition()==prior,"exact live story rollback "+expected_origin)
 check(saved_hashes()==hashes,"prior primary and backup unmodified "+expected_origin)
 var button:=false
 for b:Button in game.hud._buttons:
  if b.get_meta("action_name","")=="checkpoint_back" and b.is_visible_in_tree() and not b.disabled:button=true
 check(button,"visible enabled return action")
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await process_frame
 var old={"version":1,"chapter":9,"ending":"awaken","has_checkpoint":true,"upgrades":{"armor":1},"scrap":321,"language":"en","graphics":"performance"}
 prepare_fixture(old)
 game._menu();await frames(3)
 var prior:Dictionary=game.campaign._capture_story_transition();var hashes:=saved_hashes()
 check(obstruction(),"actual new game write obstruction")
 game.hud.action.emit("new_game",null);await frames(2);notice("menu",prior,hashes)
 game.hud.action.emit("new_game",null);await frames(2)
 check(game.state=="checkpoint_error" and saved_hashes()==hashes,"other action blocked during save error")
 game.hud.action.emit("checkpoint_back",null);await frames(2)
 check(game.state=="menu" and game.campaign.chapter==9,"return to old menu without reset")
 remove_obstruction()
 # Begin a new arc from a genuine prior valid checkpoint (test fixture),
 # using Android Back rather than a fake outcome screen.
 game._show_afterlight_offer();await frames(2)
 prior=game.campaign._capture_story_transition();hashes=saved_hashes()
 check(obstruction(),"actual next arc write obstruction")
 game.hud.action.emit("afterlight_begin",null);await frames(2);notice("ending_done",prior,hashes)
 game._system_back();await frames(2);check(game.state=="ending_done","Android Back restores arc review")
 remove_obstruction()
 game.hud.action.emit("afterlight_begin",null);await frames(20)
 check(game.campaign.chapter==10 and game.state in ["chapter","cinematic"],"arc retry enters once")
 var stored:=Campaign.new();check(stored.load_at() and stored.chapter==10,"retried arc stored")
 # Independent completed ordinary mission fixture; no claim of a gameplay win.
 # Preserve actual live scene and extraction marker through the write error.
 game._menu();await frames(4)
 prepare_fixture({"version":1,"chapter":0,"has_checkpoint":true,"upgrades":{},"scrap":50,"language":"en","graphics":"performance"})
 game._start_chapter();await frames(12)
 game.hud.action.emit("chapter_begin",null);await frames(10)
 game.campaign.progress=int(game.campaign.mission().goal);game._on_mission_complete()
 var marker:Node3D=game.exit_marker
 prior=game.campaign._capture_story_transition();hashes=saved_hashes()
 check(obstruction(),"actual ordinary advance write obstruction")
 # Position/setup only in disposable diagnostic; real Main extraction logic.
 game._advance();await frames(2);notice("play",prior,hashes)
 check(game.exit_marker==marker and game.mission_complete,"real completed objective remains in world")
 game.hud.action.emit("checkpoint_back",null);await frames(4)
 check(game.state=="play" and game.exit_marker==marker and game.campaign.progress==int(game.campaign.mission().goal),"return to original play checkpoint")
 remove_obstruction();game._advance();await frames(16)
 check(game.campaign.chapter==1 and game.campaign.scrap==62,"reward committed exactly once")
 stored=Campaign.new();check(stored.load_at() and stored.chapter==1 and stored.scrap==62,"advance stored once")
 # Arabic Foundry choice with a real +35 reward; the failed choice may be
 # retried or changed with no free reward. Diagnostic chapter fixture.
 game._menu();await frames(4)
 var f={"version":1,"chapter":Campaign.FOUNDRY_LAST,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","has_checkpoint":true,"upgrades":{},"scrap":80,"language":"ar","graphics":"performance"}
 prepare_fixture(f);game.hud.set_language("ar")
 game.campaign.progress=int(game.campaign.mission().goal);game._show_story_choice();await frames(2)
 prior=game.campaign._capture_story_transition();hashes=saved_hashes()
 check(obstruction(),"actual decision/reward storage obstruction")
 game.hud.action.emit("foundry_decision","share_forms");await frames(2);notice("foundry_ending",prior,hashes)
 check(game.hud._notice_title=="لم يُحفظ التقدم" and game.campaign.scrap==80 and game.end_pending,"Arabic error; reward and decision pending")
 game.hud.action.emit("checkpoint_back",null);await frames(2);check(game.state=="foundry_ending","return to same choice")
 remove_obstruction();game.hud.action.emit("foundry_decision","share_forms");await frames(3)
 check(game.state=="ending_done" and game.campaign.foundry_decision=="share_forms" and game.campaign.scrap==115,"choice commits +35 only once")
 game.hud.action.emit("foundry_decision","share_forms");await frames(2)
 stored=Campaign.new();check(stored.load_at() and stored.scrap==115 and stored.foundry_decision=="share_forms","double tap cannot duplicate stored reward")
 print("STORY_TRANSACTION_MAIN_GATE ",checks-fails.size(),"/",checks," failures=",JSON.stringify(fails))
 game._menu();await frames(3);game.queue_free();await process_frame;quit(1 if fails else 0)
