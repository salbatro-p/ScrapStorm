extends SceneTree
const Brain=preload("res://gameplay/companion_behavior.gd")
var checks:=0
var failed:=0
var world:Node3D
var drone:Node3D
var pilot:Node3D
var brain:RefCounted
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failed+=1
 print("CHECK ", "PASS " if ok else "FAIL ",label)
func wall(pos:Vector3,size_:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();b.collision_layer=1
 var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size_;c.shape=box
 b.add_child(c);world.add_child(b);b.position=pos;return b
func advance(n:int,markers:Array=[],enemies:Array=[])->float:
 var max_step:=0.0
 for i in range(n):
  await physics_frame
  var prior:=drone.position
  brain.tick(1.0/60,markers,enemies)
  max_step=maxf(max_step,drone.position.distance_to(prior))
 return max_step
func run()->void:
 world=Node3D.new();root.add_child(world);pilot=Node3D.new();drone=Node3D.new();world.add_child(pilot);world.add_child(drone)
 drone.position=Vector3(0,1.8,-4);pilot.position=Vector3(0,0,4)
 var barrier:=wall(Vector3(0,2,0),Vector3(30,5,.5))
 await physics_frame;await physics_frame
 brain=Brain.new();brain.bind(drone,pilot)
 var max_step:=await advance(240)
 ck(drone.position.z<-.60,"four seconds of travel cannot fly through a sealed wall")
 ck(max_step<=Brain.SPEED/60+.002 and brain.clear_at(drone.position),"actual swept motion and maximum speed, no overlap")
 barrier.queue_free();await physics_frame;await physics_frame
 await advance(150)
 ck(drone.position.distance_to(pilot.position)<4.0 and brain.state=="escort","regroups through the now-open passage")
 var marker:=Node3D.new();world.add_child(marker);marker.position=pilot.position+Vector3(0,0,-2)
 await advance(220,[marker])
 ck(brain.state=="scan" and brain.consume_cue()=="terminal","stationary player and visible terminal trigger contextual scan")
 await advance(200,[marker]);ck(brain.consume_cue().is_empty(),"same terminal does not spam repeat prompts")
 var enemy:=Node3D.new();world.add_child(enemy);enemy.position=pilot.position+Vector3(0,0,-3)
 await advance(18,[marker],[enemy])
 ck(brain.state=="evade","visible threat triggers evasive move")
 var blocker:=wall(Vector3(0,2,2.1),Vector3(30,5,.6))
 await physics_frame;await physics_frame
 await advance(30,[marker],[enemy])
 ck(brain.state!="evade","enemy behind opaque wall is not magically observed")
 var before:=drone.position;await create_timer(.2).timeout
 ck(drone.position==before,"no tick while paused means no movement")
 print("COMPANION_BEHAVIOR_GATE ",checks-failed,"/",checks," max_step=",max_step," decisions=",brain.decisions)
 world.queue_free();await process_frame;quit(1 if failed else 0)
