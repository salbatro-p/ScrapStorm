extends SceneTree
const Player=preload("res://gameplay/player.gd")
var checks:=0;var failures:=0
func _initialize()->void:call_deferred("run")
func check(b:bool,s:String)->void:
 checks+=1;print("CHECK ","PASS " if b else "FAIL ",s)
 if not b:failures+=1
func ticks(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 var scene:=Node3D.new();root.add_child(scene)
 var floor:=StaticBody3D.new();var col:=CollisionShape3D.new();var f:=BoxShape3D.new();f.size=Vector3(30,.4,30);col.shape=f;col.position.y=-.2;floor.add_child(col);scene.add_child(floor)
 var p:=Player.new();scene.add_child(p);p.global_position=Vector3.ZERO;p.active=true;await ticks(6)
 check(p.camera_mode=="fpp" and p.camera_blend==0 and p.first_person_gear.visible,"FPP default")
 var basis:Vector3=-p.camera.global_basis.z
 var before:Vector3=p.camera.global_position
 p.set_perspective("tpp");await ticks(7)
 check(p.camera_blend>0.01 and p.camera_blend<0.8 and p.camera.global_position.distance_to(before)>0.1,"interpolated actual camera motion")
 await ticks(30)
 check(p.camera_mode=="tpp" and p.camera_blend>0.999 and p.avatar.visible and not p.first_person_gear.visible,"TPP at completion")
 check((-p.camera.global_basis.z).dot(basis)>0.999,"view direction preserved")
 var clear_length:float=p.spring.get_hit_length()
 check(clear_length>3.4,"third person has full clear arm")
 p.set_perspective("fpp");await ticks(9);var middle:float=p.camera_blend;p.set_perspective("tpp");await ticks(2)
 check(absf(p.camera_blend-middle)<0.28,"rapid toggle reverses smoothly")
 await ticks(27)
 # Actual wall directly behind Saqr, near start of third-person arm.
 var wall:=StaticBody3D.new();var wc:=CollisionShape3D.new();var ws:=BoxShape3D.new();ws.size=Vector3(6,4,.35);wc.position=Vector3(0,1.4,.92);wc.shape=ws;wall.add_child(wc);scene.add_child(wall)
 p.set_perspective("fpp");await ticks(30);p.set_perspective("tpp");await ticks(30)
 check(p.spring.get_hit_length()<1.3 and p.camera.global_position.z<.81,"actual wall compresses camera without penetration")
 check(not p.avatar.visible,"close camera avoids body clipping")
 wall.queue_free();await ticks(15)
 check(p.spring.get_hit_length()>3.4 and p.avatar.visible,"camera naturally restores behind wall")
 p.set_perspective("fpp");await ticks(30)
 check(p.camera_blend<.001 and p.first_person_gear.visible and not p.avatar.visible,"return to FPP without body overlap")
 var barrel_wall:=StaticBody3D.new();var bc:=CollisionShape3D.new();var bs:=BoxShape3D.new();bs.size=Vector3(4,3,.2);bc.position=Vector3(0,1.4,-.6);bc.shape=bs;barrel_wall.add_child(bc);scene.add_child(barrel_wall);await ticks(10)
 check(p.first_person_gear.position.z>p.gear_base.z+0.05,"FPP arm retracts near surface")
 scene.queue_free();await process_frame;print("CAMERA_GATE ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
