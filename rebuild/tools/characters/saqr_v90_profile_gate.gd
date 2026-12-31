extends SceneTree
const Player=preload("res://gameplay/player.gd")
var checks=0
var fails=[]
func check(v:bool,n:String):
 checks+=1
 if not v:fails.append(n)
func _initialize():call_deferred("go")
func ticks(n:int):
 for i in n:await physics_frame
func go():
 root.size=Vector2i(1280,720)
 var stage=Node3D.new();root.add_child(stage)
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var s=BoxShape3D.new();s.size=Vector3(30,.4,30);c.shape=s;c.position.y=-.2;floor.add_child(c);stage.add_child(floor)
 var p=Player.new();stage.add_child(p);p.active=true;await ticks(10)
 var skinmesh:MeshInstance3D
 var bindnames=[]
 for m:MeshInstance3D in p.gear_model.find_children("*","MeshInstance3D",true,false):
  if m.skin!=null:skinmesh=m
 check(skinmesh!=null,"actual native skinned mesh imported")
 if skinmesh==null:print("V90_PROFILE_GATE ",JSON.stringify({"checks":checks,"fails":fails}));quit(1);return
 var sk=skinmesh.skin
 check(sk.get_bind_count()==16,"16 native joint binds")
 for i in sk.get_bind_count():bindnames.append(str(sk.get_bind_name(i)))
 var skel=skinmesh.get_node_or_null(skinmesh.skeleton) as Skeleton3D
 check(skel!=null,"actual skeleton node")
 check(p.gear_animation!=null,"actual animation player")
 for clip in ["Idle","Strike","Magnet","Pulse","Shield"]:check(p.gear_animation.has_animation(clip),"clip "+clip)
 var ids=[p.gear_model.get_instance_id(),skinmesh.get_instance_id(),sk.get_instance_id(),p.gear_animation.get_instance_id(),p.support_model.get_instance_id(),p.support_animation.get_instance_id()]
 var paths=[]
 for m in p.gear_model.find_children("*","MeshInstance3D",true,false):paths.append(str(p.gear_model.get_path_to(m)))
 p.animate_attack("plasma");await ticks(10)
 var clip=p.gear_animation.current_animation;var time=p.gear_animation.current_animation_position
 check(clip=="Pulse","actual plasma gesture")
 check(p.support_gear.visible,"support revealed")
 check(p.set_gear_render_profile(true),"compatible mobile skin swap")
 check(p.gear_mobile and p.support_mobile,"both profiles switched")
 check(p.gear_animation.current_animation==clip and abs(p.gear_animation.current_animation_position-time)<.00001,"gesture clock preserved")
 check(p.gear_model.get_instance_id()==ids[0] and skinmesh.get_instance_id()==ids[1] and skinmesh.skin.get_instance_id()==ids[2],"live mesh skin identity preserved")
 check(p.gear_animation.get_instance_id()==ids[3] and p.support_model.get_instance_id()==ids[4] and p.support_animation.get_instance_id()==ids[5],"both animation identities preserved")
 check(p.set_gear_render_profile(false),"restore full skin")
 check(not p.gear_mobile and not p.support_mobile,"both full profiles restored")
 var a=MeshInstance3D.new();a.name="QA_Invalid_Mesh";a.mesh=BoxMesh.new();p.gear_model.add_child(a)
 var before_mesh=skinmesh.mesh.get_instance_id()
 check(not p.set_gear_render_profile(true),"reject unexpected live mesh")
 check(not p.gear_mobile and not p.support_mobile and skinmesh.mesh.get_instance_id()==before_mesh,"failed preflight does not partially switch support or primary")
 p.gear_model.remove_child(a);a.queue_free()
 check(p.set_gear_render_profile(true),"successful recovery after removing invalid mesh")
 check(p.set_gear_render_profile(false),"return full")
 print("V90_PROFILE_GATE ",JSON.stringify({"checks":checks,"fails":fails,"bind_names":bindnames,"mesh_paths":paths,"actual_rig_bones":skel.get_bone_count() if skel else 0}))
 quit(0 if fails.is_empty() else 1)
