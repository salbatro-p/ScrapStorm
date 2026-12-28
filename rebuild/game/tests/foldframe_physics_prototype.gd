extends SceneTree
## Isolated physics fixture. Actual production Player movement and capsule,
## not a campaign completion. No teleport after fixture setup, no world writes
## during crossings except the explicitly labeled moving ceiling test.
const Player=preload("res://gameplay/player.gd")
var actor
var checks:=0
var failures:Array[String]=[]
var rejected:Array[String]=[]
var committed:Array[bool]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:failures.append(label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func solid(owner:Node,at:Vector3,size:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0
 var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;c.shape=sh;b.add_child(c);owner.add_child(b);b.position=at
 return b
func run()->void:
 var world:=Node3D.new();root.add_child(world)
 solid(world,Vector3(0,-.2,-3),Vector3(10,.4,20))
 solid(world,Vector3(0,1.78,-4.5),Vector3(4,1.2,5.0)) # underside Y=1.18
 solid(world,Vector3(-2,1.2,-4.5),Vector3(.3,2.4,5.0))
 solid(world,Vector3(2,1.2,-4.5),Vector3(.3,2.4,5.0))
 actor=Player.new();actor.position=Vector3(0,.05,1.0);actor.foldframe_unlocked=true;actor.active=true;actor.energy_recovery=0.0;world.add_child(actor)
 actor.foldframe.transition_rejected.connect(func(r:String):rejected.append(r))
 actor.foldframe.transition_committed.connect(func(v:bool):committed.append(v))
 await ticks(15)
 check(actor.is_on_floor(),"actual body grounded at authored start")
 actor.touch_move=Vector2(0,-1);await ticks(65);actor.touch_move=Vector2.ZERO;await ticks(18)
 var stopped:Vector3=actor.global_position
 check(stopped.z>-2.1 and actor.is_on_floor(),"normal capsule blocked before low ceiling: "+str(stopped))
 check(actor.foldframe.state=="normal","normal standing shape remains")
 actor.foldframe.request();await ticks(22)
 check(actor.foldframe.state=="compact" and actor.foldframe.collider.shape.height<1.10,"real compact capsule committed")
 check(absf(actor.energy-88.0)<.01 and committed==[true],"only one actual charge payment")
 check(actor.is_on_floor() and absf(actor.global_position.y-stopped.y)<.1,"feet preserved during fold")
 check(actor.fold_pose.active and actor.fold_pose.bounds_in_actor().end.y<1.10,"actual rigid rig articulated under ceiling")
 await ticks(20)
 check(actor.fold_wrist!=null and actor.fold_wrist.plates.size()==2 and absf(actor.fold_wrist.last_mix-1.0)<.01,"actual two first person articulated wrist rails")
 var wrist_before:Transform3D=actor.fold_wrist.plates.Rail_L.transform
 check(actor.set_gear_render_profile(true) and actor.fold_wrist.mobile_profile and actor.fold_wrist.plates.Rail_L.transform.is_equal_approx(wrist_before),"wrist mobile switches preserve compact pose")
 check(actor.set_gear_render_profile(false) and not actor.fold_wrist.mobile_profile and actor.fold_wrist.plates.Rail_L.transform.is_equal_approx(wrist_before),"wrist quality restores same pose")
 actor.touch_move=Vector2(0,-1);await ticks(58);actor.touch_move=Vector2.ZERO;await ticks(18)
 var inside:Vector3=actor.global_position
 check(inside.z<-2.45 and inside.z>-6.7 and actor.is_on_floor(),"compact achieved real interior walk: "+str(inside))
 actor.foldframe.request();await ticks(22)
 check(actor.foldframe.state=="compact" and rejected.has("clearance_blocked"),"blocked standing expansion inside tunnel")
 check(absf(actor.energy-88.0)<.01 and committed==[true],"blocked expansion no charge or commit")
 actor.set_perspective("tpp");await ticks(28)
 check(actor.camera_mode=="tpp" and actor.camera_pivot.position.y<1.1,"third-person pivot adapts to compact stance")
 actor.set_perspective("fpp");await ticks(28)
 check(actor.camera_mode=="fpp" and actor.camera_pivot.position.y<1.0,"first-person pivot adapts to compact stance")
 actor.touch_move=Vector2(0,-1);await ticks(130);actor.touch_move=Vector2.ZERO;await ticks(18)
 check(actor.global_position.z<-7.6 and actor.is_on_floor(),"walked physically through entire tunnel")
 actor.foldframe.request();await ticks(22)
 check(actor.foldframe.state=="normal" and absf(actor.foldframe.collider.shape.height-1.75)<.01 and committed==[true,false],"safe stand outside tunnel")
 await ticks(20)
 check(actor.camera_pivot.position.y>1.5,"standing camera restored")
 check(absf(actor.fold_wrist.last_mix)<.01 and not actor.fold_wrist.plates.Rail_L.transform.is_equal_approx(wrist_before),"first person wrist restored normal visible geometry")
 # Request then lose permission, without changing actor position/health.
 actor.foldframe.request();await ticks(3);actor.input_lock=true;await ticks(4);actor.input_lock=false;await ticks(20)
 check(actor.foldframe.state=="normal" and rejected.has("cancelled") and absf(actor.energy-88.0)<.01,"cancel before commit, no charge")
 # Actual second successful fold; test scene's moving physical ceiling
 # arrives after unfold starts but before commit. Body is not repositioned.
 actor.foldframe.request();await ticks(22)
 check(actor.foldframe.state=="compact" and absf(actor.energy-76.0)<.01,"second fold charges once")
 actor.foldframe.request();await ticks(4)
 var ceiling:=solid(world,actor.global_position+Vector3(0,1.78,0),Vector3(2,1.2,2))
 await ticks(22)
 check(actor.foldframe.state=="compact","moving obstacle during unfold safely rejects commit")
 check(is_instance_valid(ceiling) and actor.is_on_floor(),"actor remains supported, no teleport")
 ceiling.queue_free();await ticks(4);actor.foldframe.request();await ticks(23)
 check(actor.foldframe.state=="normal" and absf(actor.energy-76.0)<.01,"successful retry after real ceiling removed")
 print("FOLDFRAME_PROTOTYPE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures)," committed=",JSON.stringify(committed)," rejected=",JSON.stringify(rejected))
 world.queue_free();await process_frame;quit(1 if failures else 0)
