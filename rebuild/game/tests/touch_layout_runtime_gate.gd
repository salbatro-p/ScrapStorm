extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Layout=preload("res://gameplay/touch_layout.gd")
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
func touch(index:int,p:Vector2,pressed:bool,canceled:=false)->void:
 var e:=InputEventScreenTouch.new();e.index=index;e.position=p;e.pressed=pressed;e.canceled=canceled;root.push_input(e,true)
func drag(index:int,p:Vector2,relative:Vector2)->void:
 var e:=InputEventScreenDrag.new();e.index=index;e.position=p;e.relative=relative;root.push_input(e,true)
func button(name:String,value:Variant=null,exact:=false)->Button:
 for b:Button in game.hud._buttons:
  if b.is_visible_in_tree() and b.get_meta("action_name","")==name and (not exact or b.get_meta("action_value",null)==value):return b
 return null
func center(control:Control)->Vector2:return control.get_global_transform_with_canvas()*(control.size*.5)
func tap(name:String,value:Variant=null,exact:=false)->void:
 var b:=button(name,value,exact)
 check(b!=null,"actual button "+name+" "+str(value))
 if b==null:return
 var p:=center(b);touch(7,p,true);await frames(1);touch(7,p,false);await frames(2)
func wait_state(name:String)->bool:
 for i in 1500:
  if game.state==name:return true
  await process_frame
 return false
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await frames(4)
 check(game.campaign.touch_layout==Layout.RIGHT_AIM,"fresh layout default")
 var old:=Campaign.new();check(old.restore({"version":1,"chapter":0,"has_checkpoint":true,"upgrades":{}}),"legacy valid snapshot")
 check(old.touch_layout==Layout.RIGHT_AIM,"legacy defaults right")
 await tap("settings");check(game.state=="settings","title settings")
 await tap("settings_display")
 check(game.campaign.save_settings(),"known prior settings stored")
 var sha:=FileAccess.get_sha256(Campaign.SETTINGS)
 var path:=ProjectSettings.globalize_path(Campaign.SETTINGS+".pending")
 check(DirAccess.make_dir_absolute(path)==OK,"actual pending path blocked")
 await tap("touch_layout",Layout.LEFT_AIM,true)
 check(game.state=="settings_error" and game.hud.screen=="notice","localized uncommitted setting")
 check(game.campaign.touch_layout==Layout.RIGHT_AIM and game.hud.touch_layout==Layout.RIGHT_AIM,"both live and HUD rollback")
 check(FileAccess.get_sha256(Campaign.SETTINGS)==sha,"prior setting bytes untouched")
 game.hud.action.emit("new_game",null)
 check(game.state=="settings_error","unrelated action blocked")
 game._system_back();await frames(2)
 check(game.state=="settings" and game.hud._settings_page=="display" and game.hud._settings_origin=="menu","same page after Android back")
 check(DirAccess.remove_absolute(path)==OK,"remove disposable obstruction")
 await tap("touch_layout",Layout.LEFT_AIM,true)
 check(game.campaign.touch_layout==Layout.LEFT_AIM and game.hud.touch_layout==Layout.LEFT_AIM,"committed mirrored setting")
 var reload:=Campaign.new();check(reload.load_settings() and reload.touch_layout==Layout.LEFT_AIM,"persisted reload")
 check(not game.campaign.commit_touch_layout("bogus"),"invalid side rejected")
 await tap("settings_back")
 game.hud.action.emit("new_game",null)
 check(await wait_state("cinematic"),"actual new story")
 game.hud.action.emit("cinematic_skip",null)
 check(await wait_state("chapter"),"actual briefing")
 game.hud.action.emit("chapter_begin",null)
 check(await wait_state("play"),"actual first level")
 # Input positions are taken from the rendered HUD, not hardcoded assumed sides.
 for layout in [Layout.LEFT_AIM,Layout.RIGHT_AIM]:
  if game.campaign.touch_layout!=layout:
   await tap("pause");await tap("settings");await tap("settings_display");await tap("touch_layout",layout,true);await tap("settings_back");await tap("resume")
  check(game.state=="play" and game.campaign.touch_layout==layout and game.hud.touch_layout==layout,"real game layout "+layout)
  var move:=center(game.hud._hud.move_guide)
  var view:=root.get_visible_rect().size
  var look:=Vector2(view.x*.35 if layout==Layout.LEFT_AIM else view.x*.65,view.y*.49)
  check(not game.hud.owns_pointer(move) and not game.hud.owns_pointer(look),"both touch spaces free")
  var before:Vector3=game.player.global_position
  var yaw:float=game.player.yaw
  touch(0,move,true);drag(0,move+Vector2(0,-74),Vector2(0,-74))
  touch(1,look,true);drag(1,look+Vector2(35,0),Vector2(35,0))
  await ticks(10)
  check(game.move_touch==0 and game.look_touch==1 and game.player.touch_move.y<-.9,"real independent move/look "+layout)
  check(absf(angle_difference(yaw,game.player.yaw))>.01,"real camera change "+layout)
  check(before.distance_to(game.player.global_position)>.1,"real walking "+layout)
  var attack:=center(button("attack"))
  touch(2,attack,true);await ticks(2)
  check(game.attack_hold,"third finger held attack "+layout)
  touch(1,center(button("camera")),false,true);await ticks(1)
  check(game.look_touch<0 and game.move_touch==0 and game.attack_hold,"canceled look does not steal other fingers")
  touch(0,attack,false,true);await ticks(1)
  check(game.move_touch<0 and game.player.touch_move.is_zero_approx() and game.attack_hold,"canceled move over attack")
  touch(2,attack,false);await ticks(2)
  check(not game.attack_hold,"attack release")
  var prior_cam:String=game.player.camera_mode
  await tap("camera");await ticks(65)
  check(game.player.camera_mode!=prior_cam and game.player.camera_transition>=.99,"camera toggle completed")
  touch(0,move,true);drag(0,move+Vector2(0,-74),Vector2(0,-74));await ticks(2)
  await tap("pause");await ticks(2)
  check(game.state=="pause" and game.move_touch<0 and game.look_touch<0 and game.player.touch_move.is_zero_approx() and not game.attack_hold and game.hud._touch_move.is_zero_approx(),"pause clears all input and guide")
  touch(0,move,false,true);await tap("resume")
  check(game.state=="play" and game.player.touch_move.is_zero_approx(),"stale finger cannot move on return")
 check(game.campaign.save_settings(),"final preference saved")
 var final_reload:=Campaign.new();check(final_reload.load_settings() and final_reload.touch_layout==Layout.RIGHT_AIM,"switch back persisted")
 game.queue_free();await frames(5);OS.delay_msec(700);await frames(2)
 print("TOUCH_LAYOUT_RUNTIME_GATE ",checks-bad.size(),"/",checks," failures=",JSON.stringify(bad));quit(1 if bad else 0)
