extends SceneTree
const Player=preload("res://gameplay/player.gd")
var checks=0
var fails:Array[String]=[]
func check(ok:bool,label:String):
 checks+=1
 if not ok:fails.append(label)
func _initialize():call_deferred("go")
func ticks(n:int):
 for i in n:await physics_frame
func get_skin(n:Node3D)->MeshInstance3D:
 for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  if m.skin!=null:return m
 return null
func go():
 root.size=Vector2i(1280,720)
 var stage=Node3D.new();root.add_child(stage)
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=Vector3(30,.4,30);c.shape=sh;c.position.y=-.2;floor.add_child(c);stage.add_child(floor)
 var p=Player.new();stage.add_child(p);p.active=true;await ticks(12)
 var a:=get_skin(p.gear_model);var b:=get_skin(p.support_model)
 check(a!=null and b!=null,"both actual hands use continuous native skin")
 if a==null or b==null:print("V91_BILATERAL_GATE ",JSON.stringify({"checks":checks,"fails":fails}));quit(1);return
 var sa:=a.get_node_or_null(a.skeleton) as Skeleton3D
 var sb:=b.get_node_or_null(b.skeleton) as Skeleton3D
 check(sa!=null and sb!=null,"both native skeletons imported")
 if sa==null or sb==null:print("V91_BILATERAL_GATE ",JSON.stringify({"checks":checks,"fails":fails}));quit(1);return
 check(sa.get_bone_count()==16 and sb.get_bone_count()==16,"16 actual bones each")
 check(a.skin.get_bind_count()==16 and b.skin.get_bind_count()==16,"16 actual binds each")
 check(p.gear_model!=p.support_model and sa!=sb,"independent real avatar hands")
 check(p.first_person_gear.visible and not p.support_gear.visible,"one natural idle hand")
 var bone_names=[]
 for i in sa.get_bone_count():
  var name:=sa.get_bone_name(i);bone_names.append(name)
  check(sb.find_bone(name)>=0,"paired native bone "+str(name))
 for clip in ["Idle","Strike","Magnet","Pulse","Shield"]:
  check(p.gear_animation.has_animation(clip) and p.support_animation.has_animation(clip),"both clips "+clip)
 var ids=[p.gear_model.get_instance_id(),p.support_model.get_instance_id(),a.get_instance_id(),b.get_instance_id(),sa.get_instance_id(),sb.get_instance_id(),a.skin.get_instance_id(),b.skin.get_instance_id(),p.gear_animation.get_instance_id(),p.support_animation.get_instance_id()]
 p.animate_attack("plasma");await ticks(10)
 check(p.support_gear.visible and p.support_animation.current_animation=="Pulse","actual dual Plasma visual gesture")
 check(p.gear_animation.current_animation=="Pulse","primary Pulse visual gesture")
 var atime:float=p.gear_animation.current_animation_position;var btime:float=p.support_animation.current_animation_position
 check(p.set_gear_render_profile(true),"both active skinned profiles switch")
 check(p.gear_mobile and p.support_mobile,"both profiles selected")
 check(abs(p.gear_animation.current_animation_position-atime)<.00001 and abs(p.support_animation.current_animation_position-btime)<.00001,"both live gesture clocks preserved")
 check(p.gear_model.get_instance_id()==ids[0] and p.support_model.get_instance_id()==ids[1] and a.get_instance_id()==ids[2] and b.get_instance_id()==ids[3],"mesh and models preserved")
 check(sa.get_instance_id()==ids[4] and sb.get_instance_id()==ids[5] and a.skin.get_instance_id()==ids[6] and b.skin.get_instance_id()==ids[7],"both live skeletons and skin binds preserved")
 check(p.gear_animation.get_instance_id()==ids[8] and p.support_animation.get_instance_id()==ids[9],"both animators remain live")
 check(p.set_gear_render_profile(false),"restore Quality for both")
 var old_a:=a.mesh.get_instance_id();var old_b:=b.mesh.get_instance_id()
 var invalid:=MeshInstance3D.new();invalid.name="QA_Invalid_Support";invalid.mesh=BoxMesh.new();p.support_model.add_child(invalid)
 check(not p.set_gear_render_profile(true),"reject invalid support topology before primary commit")
 check(not p.gear_mobile and not p.support_mobile and a.mesh.get_instance_id()==old_a and b.mesh.get_instance_id()==old_b,"atomic rejection leaves both original resources")
 p.support_model.remove_child(invalid);invalid.queue_free()
 check(p.set_gear_render_profile(true) and p.set_gear_render_profile(false),"recover profile switch after support mismatch")
 await ticks(90)
 check(not p.support_gear.visible,"support stows after ability")
 p.set_perspective("tpp");await ticks(30)
 check(p.avatar.visible and not p.first_person_gear.visible and not p.support_gear.visible,"TPP hides both hand layers")
 p.set_perspective("fpp");await ticks(30)
 check(p.first_person_gear.visible and not p.support_gear.visible,"smooth FPP return to one hand")
 print("V91_BILATERAL_GATE ",JSON.stringify({"checks":checks,"fails":fails,"native_bones":bone_names,"primary_mesh_count":p.gear_model.find_children("*","MeshInstance3D",true,false).size(),"support_mesh_count":p.support_model.find_children("*","MeshInstance3D",true,false).size()}))
 quit(0 if fails.is_empty() else 1)
