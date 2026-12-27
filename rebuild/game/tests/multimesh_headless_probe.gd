extends SceneTree
func _initialize()->void:
 var m:=MultiMesh.new();m.transform_format=MultiMesh.TRANSFORM_3D;m.mesh=BoxMesh.new();m.instance_count=1
 m.set_instance_transform(0,Transform3D(Basis.IDENTITY,Vector3(15,3,5)))
 print("TRANSFORM ",m.get_instance_transform(0)," AABB ",m.get_aabb())
 m.custom_aabb=AABB(Vector3(14,2,4),Vector3(2,2,2))
 print("CUSTOM ",m.custom_aabb," AABB ",m.get_aabb())
 quit()
