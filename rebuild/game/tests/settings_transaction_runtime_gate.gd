extends SceneTree
## Actual Main/HUD touch selectors + real storage failures, isolated profile.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var checks:=0
var bad:Array[String]=[]
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:bad.append(label);printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for i in n:await process_frame
func ticks(n:int)->void:
 for i in n:await physics_frame
func touch(index:int,p:Vector2,pressed:bool)->void:
 var e:=InputEventScreenTouch.new();e.index=index;e.position=p;e.pressed=pressed;root.push_input(e,true)
func tap(name:String,value:Variant=null,exact:=false)->void:
 var found:Button=null
 for b:Button in game.hud._buttons:
  if b.is_visible_in_tree() and b.get_meta("action_name","")==name and (not exact or b.get_meta("action_value",null)==value):found=b;break
 check(found!=null,"actual selector "+name+" "+str(value))
 if found==null:return
 var pos:=found.get_global_transform_with_canvas()*(found.size*.5)
 touch(7,pos,true);await frames(1);touch(7,pos,false);await frames(2)
func hashes()->Array[String]:
 return [FileAccess.get_sha256(Campaign.SETTINGS),FileAccess.get_sha256(Campaign.SETTINGS+".previous")]
func bus_state()->Array:
 var values:Array=[]
 for name in ["Master","Effects","Ambience","Cues"]:
  var i:=AudioServer.get_bus_index(name);values.append([AudioServer.is_bus_mute(i),AudioServer.get_bus_volume_db(i)])
 return values
func runtime()->Dictionary:
 return {"prefs":game.campaign._settings_snapshot(),"hud":game.hud.touch_layout,"look":game.player.look_multiplier,"camera":game.player.camera_mode,"reduced":game.player.reduced_motion,"scale":root.scaling_3d_scale,"governor":game.adaptive_resolution.scale,"audio":bus_state(),"world":game.live.get_instance_id()}
func wait_state(wanted:String)->bool:
 for i in 1500:
  if game.state==wanted:return true
  await process_frame
 return false
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await frames(3)
 game.hud.action.emit("new_game",null)
 check(await wait_state("cinematic"),"actual new game")
 game.hud.action.emit("cinematic_skip",null);check(await wait_state("chapter"),"actual briefing")
 game.hud.action.emit("chapter_begin",null);check(await wait_state("play"),"actual level")
 await tap("pause");await tap("settings")
 check(game.state=="settings" and game.hud._settings_origin=="pause","actual pause settings")
 check(game.campaign.save_settings(),"initial verified settings")
 var cases=[
  ["general","language","ar"],["general","difficulty","hard"],["general","camera","tpp"],
  ["display","graphics","quality"],["display","sensitivity","high"],["display","haptics",false],["display","touch_layout","left_aim"],
  ["comfort","reduced_motion",true],["comfort","reticle","contrast"],["comfort","anchor_assist",true],
  ["audio","volume",50],["audio","sfx_volume",0],["audio","ambience_volume",50],["audio","cue_volume",0]]
 var obstruct:=ProjectSettings.globalize_path(Campaign.SETTINGS+".pending")
 for row in cases:
  var page:String=row[0];var name:String=row[1];var value:Variant=row[2]
  if game.hud._settings_page!=page:await tap("settings_"+page)
  if name=="sensitivity":
   game.adaptive_resolution.configure(.8)
   game.adaptive_resolution.evaluate(20);game.adaptive_resolution.evaluate(20)
   root.scaling_3d_scale=game.adaptive_resolution.scale
  var prior:Dictionary=runtime()
  var file_hashes:=hashes()
  check(DirAccess.make_dir_absolute(obstruct)==OK,name+" actual write obstruction")
  await tap(name,value,true)
  check(game.state=="settings_error" and game.hud.screen=="notice",name+" explicit blocked save")
  check(runtime()==prior,name+" exact live fields and renderer/audio rollback")
  check(hashes()==file_hashes,name+" prior primary and backup unchanged")
  game._system_back();await frames(2)
  check(game.state=="settings" and game.hud._settings_page==page and game.hud._settings_origin=="pause",name+" exact page restored")
  check(DirAccess.remove_absolute(obstruct)==OK,name+" remove fixture obstruction")
  await tap(name,value,true)
  var normalized:Variant=Campaign.normalized_setting(name,value)
  check(game.state=="settings" and game.campaign.get(Campaign.setting_property(name))==normalized,name+" actual committed setting")
  var disk:=Campaign.new();check(disk.load_settings() and disk.get(Campaign.setting_property(name))==normalized,name+" independent disk reload")
  check(game.live.get_instance_id()==prior.world,name+" same real sector")
  if name not in ["graphics"]:
   check(is_equal_approx(root.scaling_3d_scale,prior.scale) and is_equal_approx(game.adaptive_resolution.scale,prior.governor),name+" renderer resolution untouched")
  if name=="sensitivity":check(is_equal_approx(game.player.look_multiplier,1.4),"real look multiplier")
  if name=="camera":check(game.player.camera_mode=="tpp","real third person requested")
  if name=="reduced_motion":check(game.player.reduced_motion,"real player comfort applied")
  var committed:=hashes()
  await tap(name,value,true)
  check(hashes()==committed,name+" same value does not write primary or previous")
 var prior_hash:=hashes()
 for case in [["language","xx"],["graphics","other"],["haptics",1],["volume",NAN],["camera","invalid"],["unknown","yes"]]:
  check(game.campaign.commit_setting(case[0],case[1])==Campaign.SETTING_INVALID,"invalid rejected "+case[0])
 check(hashes()==prior_hash,"invalid preferences never touch files")
 # Restore Arabic and actual view from persistent settings. The camera remains
 # usable while a staged write fails in active gameplay, without claiming save.
 await tap("settings_back");await tap("resume");await ticks(60)
 check(game.state=="play" and game.player.camera_mode=="tpp","resume chosen camera")
 check(DirAccess.make_dir_absolute(obstruct)==OK,"active gameplay write obstruction")
 var before_camera:=hashes()
 await tap("camera");await ticks(60)
 check(game.state=="play" and game.player.camera_mode=="fpp" and game.campaign.settings_dirty,"session-only camera remains usable")
 var previous_disk:=Campaign.new();check(previous_disk.load_settings() and previous_disk.camera_mode=="tpp" and hashes()==before_camera,"failed live camera did not persist")
 check(game.hp_notice.contains("لهذه الجلسة"),"localized session-only notice")
 check(DirAccess.remove_absolute(obstruct)==OK,"remove camera obstruction")
 await tap("pause");await tap("settings");await tap("camera","fpp",true)
 var final:=Campaign.new()
 check(final.load_settings() and final.camera_mode=="fpp" and not game.campaign.settings_dirty,"same camera retries dirty setting")
 check(final.language=="ar" and final.touch_layout=="left_aim" and final.cue_volume==0 and final.anchor_assist,"all prior settings persisted")
 game.queue_free();await frames(4);OS.delay_msec(700);await frames(2)
 print("SETTINGS_TRANSACTION_RUNTIME_GATE ",checks-bad.size(),"/",checks," failures=",JSON.stringify(bad));quit(1 if bad else 0)
