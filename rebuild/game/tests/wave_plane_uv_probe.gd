extends SceneTree
func _initialize()->void:
 var mesh:=PlaneMesh.new();mesh.size=Vector2(2,2);var a:=mesh.surface_get_arrays(0)
 print("WAVE_PLANE ",a[Mesh.ARRAY_VERTEX]," UV=",a[Mesh.ARRAY_TEX_UV]," IDX=",a[Mesh.ARRAY_INDEX])
 quit()
