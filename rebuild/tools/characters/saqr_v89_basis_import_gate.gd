extends SceneTree
func _initialize():call_deferred("go")
func walk(n:Node,d:Dictionary):
 if n is MeshInstance3D and n.mesh and n.get_blend_shape_count()>0:d.mesh=n
 if n is AnimationPlayer:d.player=n
 for c in n.get_children():walk(c,d)
func go():
 var p=load("res://assets/characters/hero.glb")
 var actor=p.instantiate();root.add_child(actor);await process_frame
 var d={};walk(actor,d);var m:MeshInstance3D=d.mesh;var a:AnimationPlayer=d.player
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://tests/v89_basis_expected.json"))
 var fails=[];var checks=0;var error=0.0
 checks+=1
 if m.get_blend_shape_count()!=int(data.count):fails.append("wrong count")
 checks+=1
 if m.mesh.blend_shape_mode!=Mesh.BLEND_SHAPE_MODE_RELATIVE:fails.append("not relative mode")
 for clip in data.clips:
  a.play(clip)
  for sample in data.clips[clip]:
   a.seek(sample.time,true);a.advance(0)
   for j in int(data.count):
    var measured=m.get_blend_shape_value(j)
    var diff=abs(measured-float(sample.weights[j]))
    error=max(error,diff);checks+=1
    if diff>0.001:fails.append(str(clip)+" "+str(sample.time)+" "+str(j))
 print("V89_BASIS_GATE ",JSON.stringify({"checks":checks,"fails":fails,"max_absolute_weight_error":error,"blend_shape_mode":m.mesh.blend_shape_mode}))
 quit(0 if fails.is_empty() else 1)
