extends SceneTree
const Main=preload("res://main.tscn")
const Budget=preload("res://gameplay/render_budget.gd")
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(pass_:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if pass_ else "FAIL ",label)
 if not pass_:fails+=1
func meshes(model:Node3D)->Array[Node]:
 return model.find_children("*","MeshInstance3D",true,false)
func metrics(model:Node3D)->Dictionary:
 var triangles:=0
 var surfaces:=0
 var ids:Array[int]=[]
 var boxes:Array[AABB]=[]
 for n:MeshInstance3D in meshes(model):
  ids.append(n.get_instance_id())
  boxes.append(n.get_aabb())
  surfaces+=n.mesh.get_surface_count()
  for surface in n.mesh.get_surface_count():
   var a:Array=n.mesh.surface_get_arrays(surface)
   var ix:Variant=a[Mesh.ARRAY_INDEX]
   triangles+=int((ix.size() if ix!=null and ix.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3)
 return {"triangles":triangles,"surfaces":surfaces,"ids":ids,"boxes":boxes}
func run()->void:
 root.size=Vector2i(1280,720)
 var game=Main.instantiate();root.add_child(game)
 for i in range(6):await process_frame
 game.campaign.graphics="performance";game.campaign.restart()
 game._start_chapter();await process_frame
 game._action("chapter_begin");await physics_frame;await physics_frame
 var p=game.player
 check(p.gear_authored and p.gear_mobile,"performance uses native packed authored gear")
 if not is_instance_valid(p.gear_model):
  quit(1);return
 var low:=metrics(p.gear_model)
 check(low.surfaces==12 and low.triangles==19776,"12 surfaces including original amber lens and all triangles")
 var animator:AnimationPlayer=p.gear_animation
 var camera_id:int=p.camera.get_instance_id()
 game._action("pause")
 var clips:=["Idle","Strike","Magnet","Pulse","Shield"]
 var pivot_nodes:Array[Node]=p.gear_model.find_children("*","Node3D",true,false)
 var root_id:int=p.gear_model.get_instance_id()
 for clip in clips:
  check(animator.has_animation(clip),"native clip "+clip)
  animator.play(clip);animator.seek(animator.get_animation(clip).length*.5,true)
  var stamp:=animator.current_animation_position
  var pose:Array[Transform3D]=[]
  for n in pivot_nodes:pose.append((n as Node3D).transform)
  check(p.set_gear_render_profile(false),"restore original "+clip)
  Budget.apply_actor(p.first_person_gear,false)
  var hi:=metrics(p.gear_model)
  check(hi.surfaces==24 and hi.triangles==low.triangles,"quality geometry equal triangles, original materials "+clip)
  check(hi.ids==low.ids and p.gear_animation==animator and p.gear_model.get_instance_id()==root_id,"same live joints, no animation rebuild "+clip)
  var same_pose:=true
  for i in pivot_nodes.size():same_pose=same_pose and (pivot_nodes[i] as Node3D).transform.is_equal_approx(pose[i])
  check(same_pose and is_equal_approx(animator.current_animation_position,stamp),"actual clip time and pose preserved "+clip)
  check(p.set_gear_render_profile(true),"switch to atlas "+clip)
  Budget.apply_actor(p.first_person_gear,true)
  check(metrics(p.gear_model).surfaces==12 and p.camera.get_instance_id()==camera_id,"atlas restored, same camera "+clip)
  var opaque:=0
  var emissive:=0
  for n:MeshInstance3D in meshes(p.gear_model):
   for surface in n.mesh.get_surface_count():
    var mat:Material=n.get_surface_override_material(surface)
    check(mat is BaseMaterial3D and mat.emission_texture==null and mat.roughness_texture==null,"no redundant emission or roughness sampler "+str(n.name))
    if mat.emission_enabled:emissive+=1
    elif mat.albedo_texture!=null:opaque+=1
  check(opaque==11 and emissive==1,"eleven diffuse atlas surfaces and one original emissive lens "+clip)
 game._action("settings");game._action("graphics","quality")
 check(not p.gear_mobile and metrics(p.gear_model).surfaces==24,"real settings chooses original quality")
 game._action("graphics","performance")
 check(p.gear_mobile and metrics(p.gear_model).surfaces==12,"real settings restores atlas")
 game._action("settings_back");game._action("resume")
 check(p.camera_mode=="fpp" and p.first_person_gear.visible,"default FPP remains visible")
 game._action("camera","tpp")
 for i in range(30):await physics_frame
 check(p.camera_blend>.98 and not p.first_person_gear.visible and p.avatar.visible,"normal TPP hides gear")
 game._action("camera","fpp")
 for i in range(30):await physics_frame
 check(p.camera_blend<.02 and p.first_person_gear.visible,"normal FPP restores atlas")
 print("GAUNTLET_MOBILE_GATE ",checks-fails,"/",checks," triangles=",low.triangles," surfaces=24→",low.surfaces)
 game.queue_free();await process_frame;OS.delay_msec(750);await process_frame
 quit(1 if fails else 0)
