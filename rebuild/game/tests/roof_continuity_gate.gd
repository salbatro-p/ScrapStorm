extends SceneTree
## Isolated save/profile fixture. Damage and extraction use production functions,
## while positioning near the actual site is a test setup, not a playthrough.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const SITES:Array[Vector3]=[Vector3(3,0,19),Vector3(-17,0,10),Vector3(17,0,-1)]
var game
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,s:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",s)
 if not ok:fails+=1
func tick(n:int)->void:
 for i in n:await physics_frame
func story_locks()->Array[Node]:
 return get_nodes_in_group("destructible").filter(func(n):return bool(n.get_meta("story_support",false)))
func scars()->Array[Node]:
 return game.world._generated.find_children("SeveredRoofLock_*","Node3D",true,false)
func shutter_motion()->float:
 var max_shift:=0.0
 for n in game.world._roof_shutters:
  max_shift=maxf(max_shift,absf(n.position.x-float(n.get_meta("closed_x"))))
 return max_shift
func assert_breached(label:String)->void:
 check(story_locks().is_empty(),label+" broken supports not respawned")
 var remnants:=scars()
 check(remnants.size()==3,label+" three visible scar locations")
 for i in remnants.size():
  check(remnants[i].global_position.distance_to(SITES[i])<.001,label+" exact scar position "+str(i))
  check(remnants[i].find_children("*","CollisionObject3D",true,false).is_empty(),label+" purely flush visual scar "+str(i))
 check(shutter_motion()>1.0,label+" roof still visibly opened")
 check(get_nodes_in_group("destructible").size()==8,label+" only eight original salvage caches")
 # Query at actual player capsule-height. Old 5.1m cylindrical obstacle
 # must not return; neither an invisible collider nor saved body remains.
 for p in SITES:
  var ray=game._ray(p+Vector3(-1.45,.95,0),p+Vector3(1.45,.95,0),1)
  check(ray.is_empty(),label+" clear original lock crossing ray "+str(p))
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await tick(8)
 game.campaign.graphics="performance";game.campaign.restart()
 game._start_chapter();await tick(5);game._action("chapter_begin");await tick(5)
 check(story_locks().size()==3 and scars().is_empty(),"fresh chapter three original locks")
 check(shutter_motion()<.001,"fresh roof closed")
 for lock in story_locks():
  check(game._damage_target(lock,999.0,lock.global_position),"actual production lock destruction")
 await tick(2)
 check(game.campaign.progress==3 and game.mission_complete and story_locks().is_empty(),"three actual destructions complete objective")
 var early:=shutter_motion()
 await tick(35)
 var midway:=shutter_motion()
 await tick(100)
 var full:=shutter_motion()
 check(midway>early+.05 and full>midway+.05,"visible roof shutters animate instead of instant teleport")
 check(full>1.0,"roof shutters fully opened")
 var exit:Node3D=game.exit_marker
 check(is_instance_valid(exit),"actual extraction marker")
 game.player.global_position=exit.global_position+Vector3.UP*.12;await tick(3)
 game._action("interact");await tick(8)
 check(game.campaign.chapter==1 and game.state=="chapter","actual extraction advances to chapter two")
 game._action("chapter_begin");await tick(5)
 assert_breached("chapter two")
 # Player crosses an old support's former position with actual movement.
 game.player.global_position=SITES[0]+Vector3(0,.15,2.0)
 game.player.rotation.y=0;game.player.yaw=0;await tick(10)
 var from:Vector3=game.player.global_position
 game.player.touch_move=Vector2(0,-1)
 await tick(50)
 game.player.touch_move=Vector2.ZERO
 check(game.player.global_position.z<from.z-3.0 and game.player.global_position.y<.2,"normal movement crosses former pylon without blockage")
 var save_before:=FileAccess.get_sha256(Campaign.SAVE)
 var story_scrap:int=game.campaign.scrap
 game._action("pause");game._action("menu")
 game._action("continue");await tick(8)
 check(game.campaign.chapter==1 and game.state=="chapter" and FileAccess.get_sha256(Campaign.SAVE)==save_before,"real persisted chapter two checkpoint preserved")
 check(game.campaign.scrap<=story_scrap,"no duplicated reward on reload")
 game._action("chapter_begin");await tick(5)
 assert_breached("reloaded chapter two")
 game._action("pause");game._action("menu")
 game._action("free_play");await tick(6)
 # free play is a separate run; city challenge uses its own intact state.
 game._action("menu");game.campaign.load_at();game._action("challenge","challenge");await tick(5)
 check(game.campaign.mode=="challenge" and story_locks().size()==3 and scars().is_empty() and shutter_motion()<.001,"standalone Iron City challenge unchanged")
 game._menu();game.campaign.restart();game._start_chapter();await tick(5)
 check(story_locks().size()==3 and scars().is_empty() and shutter_motion()<.001,"true new campaign restores original locked roof")
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 print("ROOF_CONTINUITY_GATE ",checks-fails,"/",checks," early=",early," midway=",midway," full=",full)
 quit(1 if fails else 0)
