extends SceneTree
const Player=preload("res://gameplay/player.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func test(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in range(n):await physics_frame
func run()->void:
 var stage:=Node3D.new();root.add_child(stage)
 var floor:=StaticBody3D.new();var floor_shape:=CollisionShape3D.new();var slab:=BoxShape3D.new()
 slab.size=Vector3(50,0.4,50);floor_shape.shape=slab;floor_shape.position.y=-0.2;floor.add_child(floor_shape);stage.add_child(floor)
 var wall:=StaticBody3D.new();var wall_shape:=CollisionShape3D.new();var obstacle:=BoxShape3D.new()
 obstacle.size=Vector3(4,4,.35);wall_shape.shape=obstacle;wall_shape.position=Vector3(0,1.5,.9);wall.add_child(wall_shape);stage.add_child(wall)
 var player:=Player.new();stage.add_child(player);player.active=true;await ticks(8)
 var p0:Vector3=player.global_position
 player.touch_move=Vector2(0,-1)
 player.set_perspective("tpp")
 var blends:Array[float]=[];var max_delta:=0.0;var previous_cam:Vector3=player.camera.global_position
 for i in range(31):
  await physics_frame
  blends.append(player.camera_blend)
  max_delta=maxf(max_delta,player.camera.global_position.distance_to(previous_cam));previous_cam=player.camera.global_position
 test(player.global_position.distance_to(p0)>1.8,"walking continues across first FPP-to-TPP transition")
 test(blends[6]>.0 and blends[6]<.9 and blends.back()>.99,"interpolation completes while moving")
 test(player.camera.global_position.z<.725,"moving camera does not pass through rear wall")
 test(player.is_on_floor(),"moving character grounded during switch")
 var near_pos:Vector3=player.global_position
 # Continue away from obstacle, then reverse while walking.
 await ticks(40)
 test(player.spring.get_hit_length()>3.4 and player.avatar.visible,"TPP restores and real avatar visible during continued movement")
 player.set_perspective("fpp");await ticks(10)
 var middle:=player.camera_blend
 player.set_perspective("tpp");await ticks(2)
 test(absf(player.camera_blend-middle)<.25,"rapid reversal during locomotion smooth")
 await ticks(28)
 test(player.avatar.visible and not player.first_person_gear.visible,"TPP final visible body")
 player.set_perspective("fpp");await ticks(28)
 test(player.first_person_gear.visible and not player.avatar.visible,"FPP final authored arm visible")
 test(player.global_position.distance_to(near_pos)>5,"movement never frozen by camera toggle")
 print("CAMERA_MOVING_METRICS ",JSON.stringify({"max_camera_frame_displacement_m":max_delta,"total_displacement_m":player.global_position.distance_to(p0),"blend_samples":blends}))
 player.touch_move=Vector2.ZERO
 test(player.gear_authored and player.gear_animation!=null,"actual animated authored FPP asset")
 stage.queue_free();await process_frame;OS.delay_msec(550);print("MOVING_CAMERA_GATE ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
