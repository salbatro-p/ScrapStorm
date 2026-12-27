extends SceneTree
const W=preload("res://world/world.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var w:=W.new();root.add_child(w);w._init_meshes();w._sector=3
 for key in ["ring","sphere"]:
  var source:Mesh=w._meshes[key]
  var low:Mesh=w._performance_mesh(key+":opaque",source)
  print(key," source=",source.get_aabb()," low=",low.get_aabb()," match=",source.get_aabb()==low.get_aabb())
  if key=="ring":
   for rings in [12,16,20,24]:
    var m:=TorusMesh.new();m.inner_radius=.37;m.outer_radius=.5;m.rings=rings;m.ring_segments=6
    print("ring ",rings," exact=",source.get_aabb()==m.get_aabb()," ",m.get_aabb())
  else:
   for seg in [12,16,20]:
    for rings in [6,8,10]:
     var m:=SphereMesh.new();m.radius=.5;m.height=1.0;m.radial_segments=seg;m.rings=rings
     print("sphere ",seg,"x",rings," exact=",source.get_aabb()==m.get_aabb()," ",m.get_aabb())
 w.queue_free();await process_frame;quit()
