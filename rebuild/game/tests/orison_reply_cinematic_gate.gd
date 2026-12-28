extends SceneTree
const Design=preload("res://world/orison_final.gd")
const Reply=preload("res://gameplay/orison_reply_shot.gd")
const Visual=preload("res://gameplay/orison_reply_visual.gd")
var n:=0
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:failures.append(label);print("CHECK FAIL ",label)
func run()->void:
 var court:=Design.new();root.add_child(court);await physics_frame;await physics_frame
 var look:=Reply.CENTER
 var sphere:=SphereShape3D.new();sphere.radius=.15
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=sphere;query.collision_mask=1;query.collide_with_areas=false
 var space:=court.get_world_3d().direct_space_state
 check(court.find_children("*","CollisionShape3D",true,false).size()>10,"actual chamber colliders present")
 query.transform=Transform3D(Basis.IDENTITY,Vector3(5,1,-7.3))
 check(not space.intersect_shape(query,1).is_empty(),"negative sphere intersects real pillar")
 check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(3,1,-7.3),Vector3(7,1,-7.3),1)).is_empty(),"negative ray blocked by real pillar")
 for choice in ["all_voices","quiet_interval"]:
  for reduced in [false,true]:
   var first:Dictionary=Reply.pose(choice,0,reduced)
   for i in 121:
    var t:=float(i)/120.0;var shot:Dictionary=Reply.pose(choice,t,reduced);var tr:Transform3D=shot.transform
    query.transform=Transform3D(Basis.IDENTITY,tr.origin)
    check(space.intersect_shape(query,1).is_empty(),"actual camera sphere clear "+choice)
    var ray:=PhysicsRayQueryParameters3D.create(tr.origin,shot.look,1)
    check(space.intersect_ray(ray).is_empty(),"actual line of sight to bulkhead "+choice)
    check(tr.origin.is_finite() and tr.basis.is_finite() and float(shot.fov)>=58.0 and float(shot.fov)<=64.0,"finite camera and fov")
    if reduced:check(tr.is_equal_approx(first.transform),"reduced-motion camera exactly stationary")
  for lang in ["en","ar"]:
   var captions:Array=[]
   for t in [0.0,.26,.51,.76,1.0]:
    var text_:String=Reply.caption(choice,lang,t)
    if not captions.has(text_):captions.append(text_)
   check(captions.size()==4 and not captions.has(""),"four bilingual authored captions "+choice+"/"+lang)
 var visual:=Visual.new();root.add_child(visual);await process_frame
 check(visual.mesh_instance.mesh.get_surface_count()==1,"one original signal surface")
 var arrays:Array=visual.mesh_instance.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 check(verts.size()>100 and verts.size()/3<600 and arrays[Mesh.ARRAY_COLOR].size()==verts.size() and arrays[Mesh.ARRAY_TEX_UV].size()==verts.size(),"bounded actual authored geometry")
 check(visual.find_children("*","CollisionObject3D",true,false).is_empty() and visual.find_children("*","Light3D",true,false).is_empty(),"no collision or lights")
 for v in verts:check(v.is_finite(),"finite authored vertex")
 for choice in ["all_voices","quiet_interval"]:
  for reduced in [false,true]:
   visual.set_presentation(choice,.65,reduced)
   check(is_equal_approx(float(visual.material.get_shader_parameter("progress")),.65) and bool(visual.material.get_shader_parameter("quiet"))==(choice=="quiet_interval") and bool(visual.material.get_shader_parameter("reduced_motion"))==reduced,"actual shader controls")
 print("ORISON_REPLY_CINEMATIC_GATE ",n-failures.size(),"/",n," triangles=",verts.size()/3," failures=",JSON.stringify(failures.slice(0,20)))
 visual.queue_free();court.queue_free();await process_frame;quit(1 if failures else 0)
