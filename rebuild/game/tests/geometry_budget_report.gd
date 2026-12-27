extends SceneTree
const World=preload("res://world/world.gd")
func _initialize()->void:call_deferred("run")
func triangles(mesh:Mesh)->int:
 var total:=0
 for i in mesh.get_surface_count():
  var a:=mesh.surface_get_arrays(i)
  var ix:Variant=a[Mesh.ARRAY_INDEX]
  total+=int((ix.size() if ix!=null and ix.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3)
 return total
func run()->void:
 var w=World.new();root.add_child(w);w.graphics_profile="performance"
 for s in [0,5,6]:
  w.build_sector(s);await process_frame
  var rows:Array[Dictionary]=[]
  for n in w._render_batch_nodes:
   var m:MultiMesh=n.multimesh
   rows.append({"name":str(n.name),"instances":m.instance_count,"tris_each":triangles(m.mesh),"total":m.instance_count*triangles(m.mesh)})
  rows.sort_custom(func(a,b):return a.total>b.total)
  print("WORLD_BUDGET ",s," ",JSON.stringify(rows))
 w.queue_free();await process_frame;quit()
