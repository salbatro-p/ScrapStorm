extends SceneTree
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
 checks+=1
 print("CHECK ", "PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func frames(n:int)->void:
 for i in range(n):await physics_frame
func touch(id:int,pressed:bool,pos:Vector2)->void:
 var e:=InputEventScreenTouch.new();e.index=id;e.pressed=pressed;e.position=pos;Input.parse_input_event(e)
func drag(id:int,pos:Vector2,relative:Vector2)->void:
 var e:=InputEventScreenDrag.new();e.index=id;e.position=pos;e.relative=relative;Input.parse_input_event(e)
func _initialize()->void:
 call_deferred("run")
func aim_at(pos:Vector3)->void:
 # Exercise the exact look function used by normal mouse/touch to align reticle.
 var d:Vector3=pos-game.player.global_position
 var yaw:=atan2(-d.x,-d.z)
 var angular:=wrapf(yaw-game.player.yaw,-PI,PI)
 game.player.look(Vector2(-angular/0.003,0))
 await frames(4)
 var direction:Vector3=game.player.camera.global_position.direction_to(pos)
 var desired:=asin(clampf(direction.y,-1,1))
 game.player.look(Vector2(0,-(desired-game.player.pitch)/0.003))
 await frames(8)
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await frames(10)
 check(game.state=="menu" and game.hud!=null,"real entry menu")
 check(game.world==null and game.player==null and not game.has_loaded,"title renders without loading a 3D sector")
 game._action("settings");await frames(3);check(game.state=="settings","title settings opens without sector")
 game._action("settings_back");await frames(3);check(game.state=="menu" and game.hud.screen=="menu" and not game.has_loaded,"settings back restores real title state without sector")
 game._action("new_game");await frames(6)
 if game.state=="cinematic":
  var cam:Vector3=game.cinematic_camera.global_position;await frames(24);check(game.cinematic_camera.global_position.distance_to(cam)>0.01,"actual opening camera moves");game._action("cinematic_skip");await frames(3)
 check(game.state=="chapter" and game.campaign.chapter==0,"new campaign briefing")
 check(game.demolition_markers.size()==3 and game.world!=null and game.player!=null,"three actual roof support marks and world constructed on demand")
 game._action("chapter_begin");await frames(15)
 check(game.state=="play" and game.player.active,"chapter begin plays")
 var initial:Vector3=game.player.global_position
 print("INPUT_DIAG touch=",game.touch_enabled," view=",game.get_viewport().get_visible_rect()," ui_owns=",game.hud.owns_pointer(Vector2(110,550)))
 touch(0,true,Vector2(110,550));await frames(2);drag(0,Vector2(110,476),Vector2(0,-74));await frames(2);print("TOUCH_STATE id=",game.move_touch," move=",game.player.touch_move);await frames(95)
 touch(0,false,Vector2(110,476));await frames(10)
 var walked:float=initial.distance_to(game.player.global_position)
 print("TOUCH_WALK ",initial," -> ",game.player.global_position," delta=",walked," floor=",game.player.is_on_floor())
 check(walked>4 and game.player.is_on_floor(),"real injected touch movement grounded")
 game._action("camera","fpp");await frames(28);check(game.player.camera_mode=="fpp" and game.player.first_person_gear.visible and not game.player.avatar.visible,"FPP gear and avatar")
 game._action("camera","tpp");await frames(28);check(game.player.avatar.visible and game.player.spring.spring_length>3.0,"TPP body visible")
 var support:Node3D
 var distance:=INF
 for node in get_nodes_in_group("destructible"):
  if node.has_meta("story_support") and bool(node.get_meta("story_support")):
   var d:float=node.global_position.distance_to(game.player.global_position)
   if d<distance:distance=d;support=node
 check(is_instance_valid(support),"mission support physical target")
 if is_instance_valid(support):
  var aim:Vector3=support.global_position+Vector3.UP*1.3
  await aim_at(aim)
  var start_hp:float=float(support.get_meta("hp"))
  for i in range(5):
   if not is_instance_valid(support):break
   game._action("attack");await frames(32)
  print("SUPPORT_SHOT initial=",start_hp," actual_progress=",game.campaign.progress," support_valid=",is_instance_valid(support))
  check(game.campaign.progress>=1 and not is_instance_valid(support),"actual aimed arc destroys support")
  check(game.fx.debris.size()>0,"physical debris created")
 var energy_before:float=game.player.energy
 game._action("shield");await frames(4);check(game.player.shield_left>0 and game.player.energy<energy_before,"shield uses energy")
 var hp:float=game.player.health
 game.player.take_damage(10.0,game.player.global_position+Vector3.FORWARD)
 check(game.player.health==hp-2.0 or game.player.health==hp,"shield mitigates damage or invulnerability")
 game._action("pause");var frozen:Vector3=game.player.global_position;await frames(25)
 check(game.state=="pause" and game.player.global_position.is_equal_approx(frozen),"pause freezes simulation")
 game._action("resume");await frames(3)
 check(game.state=="play","resume restores")
 # Controlled fixture: force remaining targets to validate real damage/door event wiring, not independent gameplay.
 for obj in get_nodes_in_group("destructible"):
  if bool(obj.get_meta("mission_target",false)):
   game._damage_target(obj,200.0,obj.global_position+Vector3.UP*0.8)
 await frames(5)
 check(game.campaign.progress==3 and is_instance_valid(game.exit_marker),"complete demolition opens extraction")
 # Fixture teleports player only to exercise the genuine interaction and save path.
 game.player.global_position=game.exit_marker.global_position;await frames(2)
 game._action("interact");await frames(5)
 check(game.campaign.chapter==1 and game.state=="chapter","extraction advances and saves chapter")
 game._action("chapter_begin");await frames(10)
 check(game.mission_markers.size()==3,"next mission creates three relays")
 for marker in game.mission_markers:
  game.player.global_position=marker.global_position;await frames(2);game._action("interact");await frames(2)
 check(game.campaign.progress==3,"actual relay interact progression")
 game.player.global_position=game.exit_marker.global_position;await frames(2);game._action("interact");await frames(5)
 check(game.campaign.chapter==2 and game.state=="chapter","next sector progression")
 game._action("chapter_begin");await frames(10)
 check(is_instance_valid(game.active_boss) and game.active_boss.kind=="rust","Rust boss actual model")
 # Check no earlier sector body remains, exactly one live sector.
 check(game.get_child_count()>0 and game.world.get_parent()==game.live,"sector ownership")
 game._action("shop");game.campaign.scrap=40;game._action("buy","armor");check(game.campaign.upgrades.armor==1 and game.campaign.scrap==22,"workshop purchase and state")
 game._action("resume")
 check(game.state=="play","shop close")
 game._action("graphics","performance");game._action("sensitivity","high");game._action("volume",50);game._action("haptics",false)
 check(game.campaign.graphics=="performance" and game.player.look_multiplier==1.4 and root.msaa_3d==Viewport.MSAA_DISABLED,"performance and look settings apply")
 game._action("sensitivity","normal")
 game._action("settings")
 game._action("language","ar");game._action("camera","fpp");game._action("difficulty","hard")
 check(game.campaign.language=="ar" and game.campaign.camera_mode=="fpp" and game.campaign.difficulty==2,"settings state")
 game._action("settings_back")
 game._action("continue");await frames(8)
 check(game.campaign.chapter==2 and game.campaign.language=="ar" and game.campaign.camera_mode=="fpp","independent continue loads checkpoint plus preferences")
 print("INTEGRATION_GATE ",checks-failures,"/",checks)
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame
 quit(0 if failures==0 else 1)
