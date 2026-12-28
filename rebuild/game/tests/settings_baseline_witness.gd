extends SceneTree
## Actual Main + rendered HUD settings, disposable profile. Objective: quantify
## whether unchanged settings still write, failure updates live state, and look
## sensitivity unnecessarily resets the adaptive resolution governor.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var witness:Dictionary={}
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for _i in n:await process_frame
func touch(i:int,p:Vector2,pressed:bool)->void:
 var e:=InputEventScreenTouch.new();e.index=i;e.position=p;e.pressed=pressed;root.push_input(e,true)
func tap(name:String,value:Variant=null,exact:=false)->bool:
 for b:Button in game.hud._buttons:
  if b.is_visible_in_tree() and b.get_meta("action_name","")==name and (not exact or b.get_meta("action_value",null)==value):
   var p:=b.get_global_transform_with_canvas()*(b.size*.5)
   touch(9,p,true);await frames(1);touch(9,p,false);await frames(2);return true
 return false
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await frames(3)
 await tap("settings");await tap("settings_display")
 game.campaign.graphics="performance";game._apply_runtime_preferences()
 game.campaign.sensitivity="normal";game.campaign.save_settings()
 game.campaign.volume=50;game.campaign.save_settings()
 # Backup contains the previous 100% value. Repeated same-value selector should
 # not rewrite that distinct last valid checkpoint.
 var backup_hash:=FileAccess.get_sha256(Campaign.SETTINGS+".previous")
 await tap("sensitivity","normal",true)
 witness["same_value_replaced_backup"]=FileAccess.get_sha256(Campaign.SETTINGS+".previous")!=backup_hash
 # Use the production governor to reach a real lower scale by sustained low fps.
 game.adaptive_resolution.configure(.8)
 game.adaptive_resolution.evaluate(20);game.adaptive_resolution.evaluate(20)
 root.scaling_3d_scale=game.adaptive_resolution.scale
 var before:float=game.adaptive_resolution.scale
 var pre_us:=Time.get_ticks_usec()
 await tap("sensitivity","high",true)
 witness["sensitivity_before_scale"]=before
 witness["sensitivity_after_scale"]=game.adaptive_resolution.scale
 witness["sensitivity_elapsed_us_with_frames"]=Time.get_ticks_usec()-pre_us
 # Obstruct the actual staged write, not an overridden stub.
 var hash:=FileAccess.get_sha256(Campaign.SETTINGS)
 var obstruct:=ProjectSettings.globalize_path(Campaign.SETTINGS+".pending")
 witness["obstruction_created"]=DirAccess.make_dir_absolute(obstruct)==OK
 await tap("sensitivity","low",true)
 var disk:=Campaign.new();disk.load_settings()
 witness["failed_write_live"]=game.campaign.sensitivity
 witness["failed_write_display"]=game.hud.sensitivity_mode
 witness["failed_write_disk"]=disk.sensitivity
 witness["failed_write_file_unchanged"]=FileAccess.get_sha256(Campaign.SETTINGS)==hash
 witness["failed_write_state"]=game.state
 DirAccess.remove_absolute(obstruct)
 game.queue_free();await frames(3);OS.delay_msec(700);await frames(2)
 print("SETTINGS_BASELINE_WITNESS ",JSON.stringify(witness));quit(0)
