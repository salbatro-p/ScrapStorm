extends SceneTree
const Player=preload("res://gameplay/player.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 root.size=Vector2i(1280,720)
 var stage:=Node3D.new();root.add_child(stage)
 var floor:=StaticBody3D.new();var col:=CollisionShape3D.new();var slab:=BoxShape3D.new();slab.size=Vector3(120,.4,120);col.shape=slab;col.position.y=-.2;floor.add_child(col);stage.add_child(floor)
 var p:=Player.new();stage.add_child(p);p.active=true;await ticks(10)
 check(p.gear_authored and p.support_animation!=null,"two distinct authored animated hands")
 check(p.gear_model!=p.support_gear.get_child(0),"support receiver independent asset")
 check(p.first_person_gear.visible and not p.support_gear.visible and p._support_reveal==0.0,"idle uses just primary, support holstered")
 for clip in ["Idle","Strike","Magnet","Pulse","Shield"]:
  check(p.support_animation.has_animation(clip) and p.gear_animation.has_animation(clip),"both physical clip sets: "+clip)
 for size in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1920,1080),Vector2i(960,720)]:
  root.size=size;p.animate_attack("pulse");await ticks(14)
  var viewport:=root.get_visible_rect()
  var right:=p.camera.unproject_position(p.first_person_gear.to_global(Vector3(0,0,-.48)))
  var left:=p.camera.unproject_position(p.support_gear.to_global(Vector3(0,0,-.48)))
  var right_rear:=p.camera.unproject_position(p.first_person_gear.to_global(Vector3(0,0,0)))
  var left_rear:=p.camera.unproject_position(p.support_gear.to_global(Vector3(0,0,0)))
  check(viewport.has_point(right) and viewport.has_point(left),"both palms in visible viewport "+str(size))
  check(right.x>viewport.size.x*.5 and left.x<viewport.size.x*.5,"non-overlapping bilateral hands "+str(size))
  check(not viewport.has_point(right_rear) and not viewport.has_point(left_rear),"cuff origin outside visible area "+str(size))
  print("FRAMING ",JSON.stringify({"viewport":str(viewport),"right_palm":str(right),"left_palm":str(left),"right_cuff":str(right_rear),"left_cuff":str(left_rear)}))
 root.size=Vector2i(1280,720)
 await ticks(80)
 check(not p.support_gear.visible and p._support_reveal==0.0,"ordinary idle returns support below viewport")
 p.set_perspective("tpp");await ticks(28)
 check(p.avatar.visible and not p.first_person_gear.visible and not p.support_gear.visible,"normal TPP body only")
 p.look(Vector2(-380.0,85.0));await ticks(4)
 var heading:=p.yaw
 for i in range(8):
  var angle:=TAU*i/8.0;var d:=Vector2(sin(angle),-cos(angle))
  p.touch_move=Vector2.ZERO;await ticks(24)
  var start:=p.global_position
  p.touch_move=d;await ticks(45)
  var travel:Vector3=p.global_position-start;travel.y=0
  var front:Vector3=-p.camera.global_basis.z;front.y=0;front=front.normalized()
  var expected:Vector3=front.cross(Vector3.UP)*d.x-front*d.y
  var body_forward:Vector3=-p.avatar.global_basis.z;body_forward.y=0
  check(travel.normalized().dot(expected)>.98,"camera relative travel "+str(i))
  check(travel.normalized().dot(body_forward.normalized())>.98,"avatar body faces travel "+str(i))
  check(p.animation.current_animation=="StrideRun","actual contact locomotion selected "+str(i))
  check(is_equal_approx(p.yaw,heading),"camera aim unchanged by visual body "+str(i))
 p.touch_move=Vector2.ZERO;await ticks(30)
 check(not p._moving and p.animation.current_animation=="Idle","idle after real movement stops")
 p.set_perspective("fpp");await ticks(30)
 p.animate_attack("pulse");await ticks(3)
 check(p.gear_animation.current_animation=="Pulse" and p.support_animation.current_animation=="Pulse","both animated during ability")
 check(p.first_person_gear.visible and p.support_gear.visible and not p.avatar.visible,"both visible after real transition")
 await ticks(40)
 p.animate_attack("arc");await ticks(14)
 check(p.first_person_gear.position.z<p.gear_base.z-.055 and p.support_gear.position.z>p.support_base.z-.01,"strike visibly leads with primary arm")
 await ticks(40)
 p.animate_attack("magnet");await ticks(14)
 check(p.support_gear.position.z<p.support_base.z-.05 and p.first_person_gear.position.z>p.gear_base.z-.01,"magnet visibly leads with support arm")
 await ticks(85)
 check(absf(p.first_person_gear.position.z-p.gear_base.z)<.005 and p._support_reveal==0.0 and not p.support_gear.visible and p.support_gear.position.y<p.support_base.y-.50,"primary returns to rest and secondary stows smoothly below view")
 var support_anim_id:=p.support_animation.get_instance_id()
 var model_id:=p.support_model.get_instance_id()
 check(p.set_gear_render_profile(true) and p.support_mobile,"support geometry mobile atlas selected")
 check(p.set_gear_render_profile(false) and not p.support_mobile,"support original material restored")
 check(p.support_animation.get_instance_id()==support_anim_id and p.support_model.get_instance_id()==model_id,"support articulated nodes preserved through quality switch")
 # Shoulder camera compressed by a genuine collider: do not render inside
 # Saqr's body, and do not leave the player with no visible arms.
 p.look(Vector2(p.yaw/.003,0));await ticks(20)
 var rear_wall:=StaticBody3D.new()
 var rear_col:=CollisionShape3D.new();var rear_box:=BoxShape3D.new();rear_box.size=Vector3(4,4,.3)
 rear_col.shape=rear_box;rear_wall.add_child(rear_col)
 rear_wall.position=stage.to_local(p.global_position+Vector3(0,1.2,.57));stage.add_child(rear_wall)
 p.set_perspective("tpp");await ticks(30)
 check(p.spring.get_hit_length()<.82,"actual rear wall compresses shoulder camera")
 check(not p.avatar.visible and p.first_person_gear.visible and not p.support_gear.visible,"near-wall fallback shows idle primary only")
 p.animate_attack("shield");await ticks(14)
 check(p.first_person_gear.visible and p.support_gear.visible and p._support_reveal>.99,"near-wall dual ability reveals secondary without body clipping")
 rear_wall.queue_free();await ticks(6)
 check(p.avatar.visible and not p.first_person_gear.visible and not p.support_gear.visible,"shoulder camera restores after wall removed")
 stage.queue_free();await process_frame
 print("PLAYER_REFORGE_GATE ",passed,"/",passed+failed)
 quit(1 if failed else 0)
