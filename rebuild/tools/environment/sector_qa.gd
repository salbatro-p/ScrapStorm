extends SceneTree
## Isolated world geometry acceptance. Not a gameplay or device benchmark.
var failures: Array[String] = []
var checks := 0
var results: Array[Dictionary] = []
var report_path := ""
var probe_shape := CapsuleShape3D.new()

func _initialize() -> void:
	report_path = OS.get_environment("SS_WORLD_QA_REPORT")
	probe_shape.radius = 0.40
	probe_shape.height = 1.80
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		printerr("FAIL " + label)

func _floor_ok(state: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var ray = PhysicsRayQueryParameters3D.create(Vector3(p.x,2.2,p.z), Vector3(p.x,-.8,p.z),1)
	var h = state.intersect_ray(ray)
	return not h.is_empty() and absf(h.position.y) < .04 and h.normal.y > .9

func _clear(state: PhysicsDirectSpaceState3D, p: Vector3, exclude: Array[RID] = []) -> bool:
	var q = PhysicsShapeQueryParameters3D.new()
	q.shape = probe_shape
	q.transform = Transform3D(Basis.IDENTITY,Vector3(p.x,.94,p.z))
	q.collision_mask = 1
	q.exclude = exclude
	return state.intersect_shape(q,1).is_empty()

func _key(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x),roundi(p.z))

func _reachable(state: PhysicsDirectSpaceState3D, seed: Vector3) -> Dictionary:
	# Unit-meter four-neighbour flood fill; each edge midpoint is checked.
	# This is a conservative capsule clearance probe, not a navigation mesh.
	var visited = {_key(seed): true}
	var rejected: Dictionary = {}
	var todo: Array[Vector2i] = [_key(seed)]
	var idx = 0
	while idx < todo.size():
		var cell = todo[idx]
		idx += 1
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n: Vector2i = cell+d
			if absi(n.x)>37 or absi(n.y)>37 or visited.has(n) or rejected.has(n):
				continue
			if not _clear(state,Vector3(n.x,0,n.y)) or not _floor_ok(state,Vector3(n.x,0,n.y)):
				rejected[n] = true
				continue
			if not _clear(state,Vector3((n.x+cell.x)*.5,0,(n.y+cell.y)*.5)):
				continue
			visited[n] = true
			todo.append(n)
	return visited

func _anchor_ok(state: PhysicsDirectSpaceState3D,p: Vector3,reachable: Dictionary) -> bool:
	if not _floor_ok(state,p) or not _clear(state,p):
		return false
	var c = _key(p)
	if not reachable.has(c):
		return false
	for i in range(1,6):
		var t = float(i)/5.0
		var q = Vector3(lerpf(p.x,float(c.x),t),p.y,lerpf(p.z,float(c.y),t))
		if not _clear(state,q):
			return false
	return true

func _run() -> void:
	var wr = load("res://world/world.gd").new()
	root.add_child(wr)
	await process_frame
	var distinct = {}
	var roof_checks: Array[Dictionary] = []
	for i in range(5):
		var before = checks
		var data: Dictionary = wr.build_sector(i)
		_check(not data.is_empty(),"sector %d returns data" % i)
		await process_frame
		await physics_frame
		await physics_frame
		await process_frame
		var ds: PhysicsDirectSpaceState3D = wr.get_world_3d().direct_space_state
		distinct[data["landmark"]] = true
		_check(data["bounds"]==Rect2(-40,-40,80,80),"sector %d metric bounds" % i)
		_check(_floor_ok(ds,data["spawn"]),"sector %d spawn floor" % i)
		_check(_clear(ds,data["spawn"]),"sector %d spawn capsule" % i)
		var anchors: Array = data["objective_positions"]
		var enemies: Array = data["enemy_positions"]
		_check(anchors.size()==5,"sector %d 5 objectives" % i)
		_check(enemies.size()==6,"sector %d 6 enemy positions" % i)
		var reachable = _reachable(ds,data["spawn"])
		for j in range(anchors.size()):
			_check(_anchor_ok(ds,anchors[j],reachable),"sector %d objective %d clear/reachable" % [i,j])
		for j in range(enemies.size()):
			_check(_anchor_ok(ds,enemies[j],reachable),"sector %d enemy %d clear/reachable" % [i,j])
		var objects = get_nodes_in_group("destructible")
		var expected_objects = 11 if i==0 else 10
		_check(objects.size()==expected_objects,"sector %d exact demolition and salvage count" % i)
		var support_count := 0
		var cache_count := 0
		for obj in objects:
			if obj.get_meta("is_salvage_cache",false):
				cache_count += 1
				var pieces = obj.find_children("*","MeshInstance3D",true,false)
				_check(pieces.size()==2,"packed cache has two mesh submissions")
				var piece_tris := 0
				for piece in pieces:
					piece_tris += piece.mesh.get_faces().size()/3
					var colors = piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
					_check(colors!=null and colors.size()>0 and piece.material_override.vertex_color_use_as_albedo,"cache preserves vertex colors")
				_check(piece_tris==156,"packed cache preserves all original triangles")
			if obj.get_meta("story_support",false):
				support_count += 1
				_check(obj.get_meta("collision_height",0)>4.9,"story support has tall physical collision")
				_check(obj.find_child("MainLoadColumn",true,false)!=null and obj.find_child("Crown",true,false)!=null,"story support has named collapse pieces")
			_check(obj is StaticBody3D and obj.has_meta("hp") and obj.has_meta("max_hp") and obj.has_meta("salvage") and obj.get_meta("hp")>0 and obj.get_meta("salvage")>0,"sector %d salvage metadata  %s" % [i,obj.name])
			var p: Vector3 = obj.global_position
			_check(not _clear(ds,p),"sector %d salvage tangible %s" % [i,obj.name])
			_check(_clear(ds,p,[obj.get_rid()]),"sector %d salvage not inside static solid %s" % [i,obj.name])
			var collider: CollisionShape3D = obj.find_children("*","CollisionShape3D",true,false)[0]
			var cache_query = PhysicsShapeQueryParameters3D.new()
			var shrink: Shape3D = collider.shape.duplicate()
			if shrink is BoxShape3D:
				shrink.size -= Vector3(.045,.045,.045)
			elif shrink is CylinderShape3D:
				shrink.radius -= .0225
				shrink.height -= .045
			cache_query.shape = shrink
			cache_query.transform = collider.global_transform
			cache_query.collision_mask = 1
			cache_query.exclude = [obj.get_rid()]
			_check(ds.intersect_shape(cache_query,1).is_empty(),"sector %d complete cache volume nonoverlap %s" % [i,obj.name])
			var nearby := false
			for a in range(8):
				var theta = TAU*float(a)/8.0
				var q = p+Vector3(cos(theta)*2.0,0,sin(theta)*2.0)
				if _anchor_ok(ds,q,reachable):
					nearby = true
			_check(nearby,"sector %d salvage approach %s" % [i,obj.name])
		_check(cache_count==8,"sector %d preserves all 8 caches" % i)
		_check(support_count==(3 if i==0 else 0),"sector %d exact story supports" % i)
		for p in [Vector3(39,0,0),Vector3(-39,0,0),Vector3(0,0,39),Vector3(0,0,-39)]:
			_check(not _clear(ds,p),"sector %d boundary physical %s" % [i,p])
		var individual_meshes = wr.find_children("*","MeshInstance3D",true,false)
		var individual_triangles := 0
		for piece in individual_meshes:
			individual_triangles += piece.mesh.get_faces().size()/3
		if i<4:
			var hull_packs = wr.find_children("PackedHullMaterial_*","MeshInstance3D",true,false)
			var hull_triangles := 0
			for piece in hull_packs:
				hull_triangles += piece.mesh.get_faces().size()/3
			_check(hull_packs.size()==9,"sector %d roof merged to 9 material draws" % i)
			_check(hull_triangles==720,"sector %d merged roof preserved all 720 triangles" % i)
		var fixture: Array = wr.get("_rotating_fixtures")
		if not fixture.is_empty():
			var rotor: Node3D = fixture[0]["node"]
			var rot: float = rotor.rotation.z
			await process_frame
			await process_frame
			_check(not is_equal_approx(rot,rotor.rotation.z),"sector %d mechanical fixture rotates in real process frames" % i)
		var visible_instances := 0
		var tris := 0
		var batch_count := 0
		var meshes = wr.find_children("*","MultiMeshInstance3D",true,false)
		for multi in meshes:
			var mm: MultiMesh = multi.multimesh
			visible_instances += mm.instance_count
			tris += (mm.mesh.get_faces().size()/3)*mm.instance_count
			batch_count += 1
		_check(batch_count>10 and visible_instances>100,"sector %d production batches present" % i)
		_check(tris<250000,"sector %d static batched geometry below 250k triangles" % i)
		var record: Dictionary = data["build_report"].duplicate()
		record["checks"] = checks-before
		record["reachable_meter_cells"] = reachable.size()
		record["batched_mesh_instances"] = visible_instances
		record["batched_triangles"] = tris
		record["render_batches"] = batch_count
		record["individual_meshes"] = individual_meshes.size()
		record["individual_triangles"] = individual_triangles
		record["total_mesh_triangles"] = tris+individual_triangles
		record["animated_fixtures"] = fixture.size()
		results.append(record)
		print("SECTOR " + JSON.stringify(record))
		if i==0:
			var shutters: Array = wr.get("_roof_shutters")
			_check(shutters.size()==2,"Iron City two actual canopy shutters")
			var closed: Array[float] = []
			var sky_before = wr.get("_sector_environment").sky
			var fog_before: float=wr.get("_sector_environment").fog_sky_affect
			for shutter in shutters:
				closed.append(shutter.position.x)
			wr.set_roof_open(true)
			var opened: Array[float] = []
			for j in range(shutters.size()):
				opened.append(shutters[j].position.x)
				_check(absf(opened[j])>absf(closed[j])+4.5,"actual shutter travel")
			_check(wr.get("_sector_environment").sky!=sky_before,"revealed real sky resource")
			_check(wr.get("_sector_environment").fog_sky_affect==0.0,"opened sky fog does not obscure stars")
			_check(wr.get("_sector_environment").sky.sky_material.get_shader_parameter("focal_star_strength")>1.0,"first star shader parameter enabled")
			wr.set_roof_open(false)
			_check(wr.get("_sector_environment").sky==sky_before,"closed sky resource restored")
			_check(is_equal_approx(wr.get("_sector_environment").fog_sky_affect,fog_before),"closed sky fog restored")
			for j in range(shutters.size()):
				_check(is_equal_approx(shutters[j].position.x,closed[j]),"shutter closing is reversible")
			roof_checks.append({"closed_x":closed,"opened_x":opened})
			# Verify world contract for removal independently of root damage logic:
			# queue-free only a story support, then ensure the previously occupied
			# full capsule is physically clear. This is not a combat simulation.
			for obj in objects:
				if obj.get_meta("story_support",false):
					var occupied: Vector3 = obj.global_position
					obj.queue_free()
					await process_frame
					await physics_frame
					await physics_frame
					_check(_clear(ds,occupied),"removed support releases real collision")
					break
			_check(get_nodes_in_group("destructible").size()==10,"removing one support leaves others")
	_check(distinct.size()==5,"all 5 distinct landmarks")
	_check(wr.build_sector(-1).is_empty(),"invalid sector returns empty")
	_check(get_nodes_in_group("destructible").size()==10,"invalid sector preserves current world")
	var rebuilt = wr.build_sector(0)
	await process_frame
	await physics_frame
	await process_frame
	_check(get_nodes_in_group("destructible").size()==11,"repeat sector replacement does not duplicate bodies")
	_check(rebuilt["sector_code"]=="IC–01","sector replacement correct")
	var report = {"engine":Engine.get_version_info(),"checks":checks,"failures":failures,"sectors":results,"roof_shutters":roof_checks,"scope":"isolate native Godot physics; no mobile GPU claim"}
	if not report_path.is_empty():
		var file = FileAccess.open(report_path,FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(report,"  "))
	print("SS_WORLD_QA "+JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
