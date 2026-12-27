extends SceneTree
## Export exact engine-emitted geometry/instances for offline artistic review
## when no display driver capable of Godot rendering is available. This is
## deliberately NOT a Godot screenshot export and does not measure game FPS.

var output_path := ""
var meshes: Dictionary = {}
var materials: Dictionary = {}
var mesh_ids: Dictionary = {}
var mat_ids: Dictionary = {}
var objects: Array = []
var labels: Array = []

func _initialize() -> void:
	output_path = OS.get_environment("SS_WORLD_REVIEW_DIR")
	if output_path.is_empty():
		printerr("SS_WORLD_REVIEW_DIR missing")
		quit(2)
		return
	call_deferred("_run")

func _vec3(p: Vector3) -> Array:
	return [p.x,p.y,p.z]

func _xf(t: Transform3D) -> Array:
	return [_vec3(t.basis.x),_vec3(t.basis.y),_vec3(t.basis.z),_vec3(t.origin)]

func _rgba(c: Color) -> Array:
	return [c.r,c.g,c.b,c.a]

func _mesh_id(m: Mesh) -> String:
	var key = m.get_instance_id()
	if mesh_ids.has(key):
		return mesh_ids[key]
	var mid = "mesh_%03d" % mesh_ids.size()
	mesh_ids[key] = mid
	var surfaces: Array = []
	for i in range(m.get_surface_count()):
		var a: Array = m.surface_get_arrays(i)
		var verts: Array = []
		var normals: Array = []
		var uv: Array = []
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			verts.append(_vec3(p))
		if a[Mesh.ARRAY_NORMAL]!=null:
			for p: Vector3 in a[Mesh.ARRAY_NORMAL]:
				normals.append(_vec3(p))
		if a[Mesh.ARRAY_TEX_UV]!=null:
			for p: Vector2 in a[Mesh.ARRAY_TEX_UV]:
				uv.append([p.x,p.y])
		var colors: Array = []
		if a[Mesh.ARRAY_COLOR]!=null:
			for c: Color in a[Mesh.ARRAY_COLOR]:
				colors.append(_rgba(c))
		var ids: Array = []
		if a[Mesh.ARRAY_INDEX]!=null:
			for q: int in a[Mesh.ARRAY_INDEX]:
				ids.append(q)
		else:
			for q in range(verts.size()):
				ids.append(q)
		surfaces.append({"vertices":verts,"normals":normals,"uv":uv,"colors":colors,"indices":ids})
	meshes[mid] = surfaces
	return mid

func _mat_id(mat: Material) -> String:
	if mat==null:
		return ""
	var key = mat.get_instance_id()
	if mat_ids.has(key):
		return mat_ids[key]
	var mid = "mat_%03d" % mat_ids.size()
	mat_ids[key] = mid
	if mat is StandardMaterial3D:
		materials[mid] = {"type":"standard","name":mat.resource_name,"rgba":_rgba(mat.albedo_color),"roughness":mat.roughness,"metallic":mat.metallic,"emission":_rgba(mat.emission) if mat.emission_enabled else [0,0,0,1],"emission_energy":mat.emission_energy_multiplier if mat.emission_enabled else 0,"vertex_color":mat.vertex_color_use_as_albedo,"vertex_color_is_srgb":mat.vertex_color_is_srgb}
	elif mat is ShaderMaterial and mat.shader.resource_path.ends_with("sector_floor.gdshader"):
		record_floor(mid,mat)
	elif mat is ShaderMaterial and mat.shader.resource_path.ends_with("hull_light_shaft.gdshader"):
		materials[mid] = {"type":"shaft","name":"Compatibility atmospheric proxy"}
	else:
		materials[mid] = {"type":"planet","name":"Procedural Planet proxy"}
	return mid

func record_floor(mid: String, mat: ShaderMaterial) -> void:
	materials[mid] = {"type":"floor","name":"Floor shader proxy","style":mat.get_shader_parameter("sector_style"),"base":_rgba(mat.get_shader_parameter("base_color")),"accent":_rgba(mat.get_shader_parameter("accent_color")),"seam":_rgba(mat.get_shader_parameter("seam_color")),"tile_scale":mat.get_shader_parameter("tile_scale"),"roughness":mat.get_shader_parameter("roughness_value"),"metallic":mat.get_shader_parameter("metalness")}

func _collect(node: Node) -> void:
	# Dummy RenderingServer does not retain GPU buffer transforms; they
	# are recorded directly from the builder's authoritative batch arrays.
	if node is MultiMeshInstance3D:
		pass
	elif node is MeshInstance3D and node.mesh!=null:
		objects.append({"name":str(node.name),"mesh":_mesh_id(node.mesh),"material":_mat_id(node.material_override),"transform":_xf(node.global_transform)})
	elif node is Label3D:
		labels.append({"text":node.text,"size":node.pixel_size*node.font_size,"color":_rgba(node.modulate),"transform":_xf(node.global_transform)})
	for child in node.get_children():
		_collect(child)

func _run() -> void:
	var wr = load("res://world/world.gd").new()
	root.add_child(wr)
	DirAccess.make_dir_recursive_absolute(output_path)
	for i in range(5):
		objects.clear()
		labels.clear()
		meshes.clear()
		materials.clear()
		mesh_ids.clear()
		mat_ids.clear()
		var data: Dictionary = wr.build_sector(i)
		await process_frame
		await process_frame
		_collect(wr)
		var source_batches: Dictionary = wr.get("_batches")
		for key in source_batches:
			var record: Dictionary = source_batches[key]
			var mid = _mesh_id(record["mesh"])
			var maid = _mat_id(record["material"])
			var transforms: Array = record["transforms"]
			for j in range(transforms.size()):
				objects.append({"name":"Batch_"+str(key).replace(":","_")+"_%04d"%j,"mesh":mid,"material":maid,"transform":_xf(wr.global_transform*transforms[j])})
		var f = FileAccess.open(output_path.path_join("sector_%d.json"%i),FileAccess.WRITE)
		if not f:
			printerr("Could not write review geometry")
			quit(3)
			return
		f.store_string(JSON.stringify({"sector":i,"name":data["sector_name"],"landmark":data["landmark"],"objects":objects,"meshes":meshes,"materials":materials,"labels":labels}))
		print("EXPORTED %d %d instances %d unique meshes %d labels"%[i,objects.size(),meshes.size(),labels.size()])
		f.close()
	quit(0)
