extends SceneTree
func _initialize():call_deferred("go")
func walk(n:Node,d:Dictionary):
 if n is MeshInstance3D and n.mesh and n.get_blend_shape_count()>0:d.mesh=n
 if n is AnimationPlayer:d.player=n
 for c in n.get_children():walk(c,d)
func go():
 var actor=load("res://assets/characters/hero.glb").instantiate();root.add_child(actor);await process_frame
 var d={};walk(actor,d);var m:MeshInstance3D=d.mesh;var a:AnimationPlayer=d.player
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://tests/v89_basis_expected.json"))
 var fails=[];var checks=0;var max_weight_error=0.0;var max_model_error=0.0
 var surface=m.mesh.surface_get_arrays(0)
 var positions:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
 var shapes=m.mesh.surface_get_blend_shape_arrays(0)
 var delta_arrays:Array[PackedVector3Array]=[]
 for shape in shapes:
  var vv:PackedVector3Array=shape[Mesh.ARRAY_VERTEX];var ds=PackedVector3Array();ds.resize(vv.size())
  for i in vv.size():ds[i]=vv[i]-positions[i]
  delta_arrays.append(ds)
 checks+=1
 if m.get_blend_shape_count()!=int(data.count):fails.append("wrong count")
 checks+=1
 if m.mesh.blend_shape_mode!=Mesh.BLEND_SHAPE_MODE_NORMALIZED:fails.append("not normalized mode")
 checks+=1
 if shapes.size()!=int(data.count):fails.append("wrong blend arrays")
 for clip in data.clips:
  a.play(clip)
  for sample in data.clips[clip]:
   a.seek(sample.time,true);a.advance(0)
   var diff:PackedFloat32Array=PackedFloat32Array();diff.resize(int(data.count))
   var sum=0.0
   for j in int(data.count):
    var measured=m.get_blend_shape_value(j);sum+=measured
    diff[j]=measured-float(sample.weights[j])
    max_weight_error=max(max_weight_error,abs(diff[j]));checks+=1
    if measured < -0.0002 or measured>1.0002:fails.append("unbounded "+str(clip))
   checks+=1
   if abs(sum-1.0)>0.001:fails.append("not convex "+str(clip))
   var peak=0.0
   for i in positions.size():
    var dv=Vector3.ZERO
    for j in int(data.count):
     dv+=delta_arrays[j][i]*diff[j]
    peak=max(peak,dv.length())
   max_model_error=max(max_model_error,peak);checks+=1
   if peak>.001:fails.append("model prediction >1mm "+str(clip))
 print("V89_NORMALIZED_GATE ",JSON.stringify({"checks":checks,"fails":fails,"max_absolute_weight_error":max_weight_error,"max_mesh_space_prediction_error_m":max_model_error,"blend_shape_mode":m.mesh.blend_shape_mode,"actual_vertices":positions.size()}))
 quit(0 if fails.is_empty() else 1)
