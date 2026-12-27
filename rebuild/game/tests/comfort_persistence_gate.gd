extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var checks:=0
var fails:=0
var game
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func _initialize()->void:call_deferred("run")
func run()->void:
 var old:=Campaign.new()
 check(old.restore({"version":1,"chapter":0,"upgrades":{},"has_checkpoint":true}) and not old.reduced_motion and old.reticle_style=="standard","legacy checkpoint defaults preserve original motion and reticle")
 var path:="user://comfort-migration.json"
 var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify({"version":1,"language":"ar","graphics":"performance","camera":"tpp","reticle":"invalid","reduced_motion":"not bool"}));f.close()
 check(old.load_settings(path) and old.language=="ar" and old.camera_mode=="tpp" and old.reticle_style=="standard" and not old.reduced_motion,"malformed optional keys safely fall back, old preferences retained")
 old.reduced_motion=true;old.reticle_style="focus";check(old.save_settings(path),"actual atomic preferences file")
 var restored:=Campaign.new();check(restored.load_settings(path) and restored.reduced_motion and restored.reticle_style=="focus","independent preference readback")
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await ticks(8)
 game._action("new_game");await ticks(8)
 if game.state=="cinematic":game._action("cinematic_skip");await ticks(8)
 if game.state=="chapter":game._action("chapter_begin")
 await ticks(15)
 check(game.state=="play" and not game.player.reduced_motion,"FPP default legacy game enters play")
 game._action("pause");game._action("settings");game.hud._dispatch("settings_comfort",null)
 game.hud._dispatch("reduced_motion",true)
 game.hud._dispatch("reticle","contrast")
 check(game.campaign.reduced_motion and game.campaign.reticle_style=="contrast" and game.player.reduced_motion,"UI dispatch drives actual game preferences")
 var readback:=Campaign.new();check(readback.load_settings() and readback.reduced_motion and readback.reticle_style=="contrast","independent runtime settings readback")
 game._action("settings_back");game._action("resume");await ticks(5)
 var cross=game.hud._hud.crosshair
 check(cross.style=="contrast" and cross.mouse_filter==Control.MOUSE_FILTER_IGNORE,"contrast marker active, passive hit target")
 var center:Vector2=cross.get_global_transform_with_canvas()*(cross.size*.5)
 check(center.distance_to(root.get_visible_rect().size*.5)<.5,"aim center unshifted")
 var start:Vector3=game.player.global_position
 game.player.touch_move=Vector2(0,-.9)
 var max_bob:=0.0
 for i in range(45):
  await physics_frame
  max_bob=maxf(max_bob,absf(game.player.first_person_gear.position.x-game.player.gear_base.x))
 game.player.touch_move=Vector2.ZERO
 check(game.player.global_position.distance_to(start)>2.5 and max_bob<.001,"actual normal movement without cosmetic hand bob")
 var hp:float=game.player.health;game.player.take_damage(9.0,game.player.global_position+Vector3(0,0,-2))
 await ticks(3)
 check(game.player.health<hp and game.player.camera.h_offset==0.0 and game._screen_shake==0.0,"actual damage unchanged, shake suppressed")
 check(game.hud._hud.crosshair.threats.size()>0,"incoming hit indication retained")
 game._action("pause");game._action("settings");game.hud._dispatch("settings_comfort",null);game.hud._dispatch("reduced_motion",false);game.hud._dispatch("reticle","focus");game._action("settings_back");game._action("resume");await ticks(28)
 check(not game.player.reduced_motion and game.hud._hud.crosshair.style=="focus","normal motion restored, focus dot active")
 game.player.touch_move=Vector2(0,-.9);max_bob=0.0
 for i in range(45):
  await physics_frame
  max_bob=maxf(max_bob,absf(game.player.first_person_gear.position.x-game.player.gear_base.x))
 game.player.touch_move=Vector2.ZERO
 check(max_bob>.005,"normal cosmetic hand bob retained")
 hp=game.player.health;game.player.take_damage(9.0,game.player.global_position+Vector3(0,0,-2));await ticks(2)
 check(game.player.health<hp and game._screen_shake>0.0,"normal motion keeps actual damage shake")
 game._action("camera","tpp");await ticks(35)
 check(game.player.camera_mode=="tpp" and game.player.camera_transition>=.99,"motion comfort leaves smooth TPP switch")
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame
 print("COMFORT_GATE ",checks-fails,"/",checks)
 quit(1 if fails else 0)
