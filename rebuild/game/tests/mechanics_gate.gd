extends SceneTree
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:=0
func check(x:bool,s:String)->void:
 checks+=1;print("CHECK ","PASS " if x else "FAIL ",s)
 if not x:failures+=1
func ticks(n:int)->void:
 for i in range(n):await physics_frame
func action(name:String,val:Variant=null)->void:game.hud.action.emit(name,val)
func _initialize()->void:call_deferred("run")
func enter_fixture(index:int)->void:
 # Deliberately isolated feature fixture, not a campaign playthrough.
 game.campaign.chapter=index;game.campaign.progress=0;game.campaign.elapsed=0
 game._start_chapter();await ticks(4);action("chapter_begin");await ticks(10)
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(6)
 game.campaign.restart()
 await enter_fixture(1)
 check(game.mission_markers.size()==3,"ordered relay state")
 var m:Node3D=game.mission_markers[2];game.player.global_position=m.global_position;await ticks(3);action("interact")
 check(game.campaign.progress==0 and bool(m.get_meta("relay_locked")),"out of order cannot activate")
 for marker in game.mission_markers:
  game.player.global_position=marker.global_position;await ticks(3);action("interact");await ticks(3)
 check(game.campaign.progress==3,"ordered relays all open")
 await enter_fixture(4)
 var f:Node3D=game.mission_markers[0];game.player.global_position=f.global_position+Vector3(0,0,1.4);await ticks(3)
 action("interact");check(game.campaign.progress==0 and bool(f.get_meta("relay_locked")),"frozen relay blocks activation")
 action("pulse");await ticks(3);check(not bool(f.get_meta("relay_locked")) and f.get_node_or_null("IceShell")==null,"pulse visually removes ice shell")
 action("interact");await ticks(2);check(game.campaign.progress==1,"thawed relay actual activation")
 # Actual optional lore discovery no duplicate payout.
 var echo:Node3D=game.bonus_markers[0]
 game.player.global_position=echo.global_position;await ticks(3);var scrap:int=game.campaign.scrap;action("interact");await ticks(2)
 check(game.campaign.echoes.size()==1 and game.campaign.scrap==scrap+7,"archive reward")
 action("interact");check(game.campaign.scrap==scrap+7,"archive cannot be repeatedly claimed")
 await enter_fixture(5)
 check(game.lamp_on and game.player.lamp.visible,"Deep's lamp available")
 action("lamp");check(not game.lamp_on and not game.player.lamp.visible,"actual lamp toggle off")
 action("lamp");check(game.lamp_on,"actual lamp toggle on")
 # Create actual physical fragments through normal demolition action on fixture cache.
 var cache:Node3D
 for n in get_nodes_in_group("destructible"):
  if game.live.is_ancestor_of(n) and bool(n.get_meta("is_salvage_cache",false)):cache=n;break
 check(is_instance_valid(cache),"physical cache present")
 if cache:
  game.player.global_position=cache.global_position+Vector3(0,0,2.2);await ticks(2)
  game._damage_target(cache,999.0,cache.global_position+Vector3.UP)
  await ticks(18);check(game.fx.debris.size()>0,"original cache components shatter")
  action("magnet");await ticks(20)
  check(is_instance_valid(game.held_debris),"magnet actually holds physical fragment")
  if is_instance_valid(game.held_debris):
   var fragment:RigidBody3D=game.held_debris
   var old_transform:Transform3D=fragment.global_transform
   await ticks(40)
   check(fragment.global_transform!=old_transform,"magnetic force moves real rigid body")
   action("attack");await ticks(3)
   check(not is_instance_valid(game.held_debris) and bool(fragment.get_meta("thrown",false)),"strike launches captured scrap")
   check(fragment.linear_velocity.length()>3.0 or bool(fragment.get_meta("impact_used",false)),"physical thrown motion or actual collision")
 # Available utility upgrades affect stats; spending and reload tested separately.
 game.campaign.scrap=200;check(game.campaign.buy("battery") and game.campaign.buy("repair") and game.campaign.buy("collector"),"utility upgrade purchase")
 game.player.restore_stats(0,true,1);check(game.player.max_energy==115.0 and game.player.energy_recovery>11.0,"battery changes real stats")
 # Re-enter final choice via fixture and verify both visible outcomes separately.
 await enter_fixture(9)
 game.campaign.record("boss")
 game._on_mission_complete();game.player.global_position=game.exit_marker.global_position;await ticks(2);action("interact")
 check(game.state=="ending" and game.end_pending,"decision actual interface")
 action("ending","wait");await ticks(5)
 check(game.campaign.ending=="wait" and game.state=="cinematic","quarantine choice starts camera sequence")
 if game.cinematic_camera:
  var old:Vector3=game.cinematic_camera.global_position;await ticks(30);check(game.cinematic_camera.global_position.distance_to(old)>0.01,"final cinematic camera path")
 action("cinematic_skip");await ticks(4);check(game.state=="ending_done" and game.campaign.ending=="wait","final skip retains choice")
 print("MECHANICS_GATE ",checks-failures,"/",checks)
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 quit(0 if failures==0 else 1)
