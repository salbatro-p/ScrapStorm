extends SceneTree
## Actual Main/Enemy/physics fixture. Set positions only for controlled ability
## reproduction, not a campaign playthrough. The original methods are exercised.
const Main=preload("res://main.tscn")
const Waypoint=preload("res://gameplay/waypoint.gd")
var game
var checks:=0
var fails:=0
func ck(ok:bool,n:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",n)
func frames(n:int)->void:
 for i in n:await physics_frame
func action(n:String)->void:game.hud.action.emit(n,null)
func _initialize()->void:call_deferred("run")
func spawn_at(x:float,z:float):
 var e=game._spawn_enemy("patrol",Vector3(x,100,z));e.max_health=200.;e.health=200.;e.set_physics_process(false);return e
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 var yaw:=atan2(-d.x,-d.z);var pitch:=asin(clampf(d.y,-1,1))
 game.player.look(Vector2(-wrapf(yaw-game.player.yaw,-PI,PI)/.003,-(pitch-game.player.pitch)/.003))
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await frames(6)
 game.campaign.restart();game.campaign.chapter=1;game._start_chapter();await frames(4);action("chapter_begin");await frames(8)
 ck(game.state=="play","production gameplay entry")
 game.campaign.upgrades["chronometer"]=1;game.campaign.upgrades["meteor"]=1
 for e in get_nodes_in_group("enemy"):e.queue_free()
 await frames(2);game.set_physics_process(false);game.player.set_physics_process(false)
 game.player.global_position=Vector3(0,100,0);game.player.set_perspective("fpp");game.player.camera_transition=1.;game.player.camera_blend=0.;game.player._camera_geometry()
 var first=spawn_at(0,-6);var second=spawn_at(3.3,-6.3);var third=spawn_at(6.5,-6.6);var covered=spawn_at(0,-10.9);var rear=spawn_at(0,6)
 var block:=StaticBody3D.new();block.collision_layer=1;block.collision_mask=0;var shape:=CollisionShape3D.new();var wall:=BoxShape3D.new();wall.size=Vector3(2.5,3.,.35);shape.shape=wall;block.add_child(shape);game.live.add_child(block);block.global_position=Vector3(0,101.2,-8.5)
 await frames(5);aim(first.global_position+Vector3.UP*.85);await frames(2)
 game.player.energy=100.;game.cooldowns["slow"]=0.;var old_time:=Engine.time_scale;action("slow")
 var new_version:bool=game.has_method("_servo_jam_targets")
 print("WITNESS_JAM visible ",first.slow_remaining," ",second.slow_remaining," ",third.slow_remaining," covered=",covered.slow_remaining," rear=",rear.slow_remaining," energy=",game.player.energy)
 ck(first.slow_remaining>0 and second.slow_remaining>0 and third.slow_remaining>0,"three visible surveyed conductors affected")
 ck(is_equal_approx(Engine.time_scale,old_time),"global clock untouched")
 ck(covered.slow_remaining==0 and rear.slow_remaining==0,"wall and rear no Servo Jam")
 ck(is_equal_approx(game.player.energy,70.),"exact jammer cost")
 game.player.energy=100.;game.cooldowns["meteor"]=0.;action("meteor")
 print("WITNESS_CASCADE health ",first.health," ",second.health," ",third.health," covered=",covered.health," rear=",rear.health," energy=",game.player.energy)
 ck(is_equal_approx(first.health,115.),"first true conductor takes 85")
 ck(is_equal_approx(second.health,152.),"second conductor takes 48")
 ck(is_equal_approx(third.health,174.),"third conductor takes 26")
 ck(is_equal_approx(covered.health,200.) and is_equal_approx(rear.health,200.),"cascade cannot damage through wall or behind initial chain")
 ck(is_equal_approx(game.player.energy,55.),"only one actual cascade cost")
 game.cooldowns["meteor"]=0.;game.player.energy=100.;aim(game.player.global_position+Vector3.UP*40+Vector3.RIGHT*10);await frames(2);action("meteor")
 print("WITNESS_EMPTY energy=",game.player.energy," cooldown=",game.cooldowns["meteor"])
 ck(is_equal_approx(game.player.energy,100.) and game.cooldowns["meteor"]==0.,"empty target no cost and no cooldown")
 if new_version:
  var signature:Dictionary={}
  for pair in [["EXTRACTION","exit"],["ARCHIVE ECHO","record"],["LOCK GUARDIAN","threat"],["SUPPORT 01","demolition"],["CONDUIT","station"]]:
   var marker=Waypoint.new();marker.set_meta("caption_en",pair[0]);game.live.add_child(marker)
   ck(marker.marker_kind==pair[1],"physical marker category "+pair[1])
   ck(marker.orb.mesh is BoxMesh and marker.beam.mesh is BoxMesh,"solid mechanical transponder and antenna")
   ck(marker.beam.mesh.size.y<.4,"no tall fantasy light pillar")
   signature[str(marker.ring.mesh.get_faces()).sha256_text()]=pair[1]
   marker.mark_done();ck(not marker.ring.visible and not marker.chassis.visible and not marker.label.visible,"completion retires all geometry")
  ck(signature.size()==5,"five non-color marker silhouettes")
  var receiver=Waypoint.new();receiver.title="SIGNATURE";game.live.add_child(receiver)
  receiver.global_position=Vector3(0,100,-3);receiver.set_meta("thread_attuned",false);receiver.set_relay_visual("resonance",false,0)
  ck(receiver.orb.global_position.distance_to(game._thread_center(receiver))<.001,"Echo Thread aim physically matches visible receiver")
  ck(receiver.chassis.has_node("ReceiverMast"),"receiver attached to grounded mast")
  receiver.mark_done();ck(not receiver.chassis.visible and not receiver.orb.visible,"receiver and mast retire when completed")
 print("INDUSTRIAL_MODULE_GATE ",checks-fails,"/",checks)
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame;quit(1 if fails else 0)
