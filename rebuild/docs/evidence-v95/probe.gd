extends SceneTree
func _initialize() -> void:
	call_deferred("_probe")
func _probe() -> void:
	var packed := load("res://hero.glb") as PackedScene
	if packed == null:
		push_error("GLB not imported")
		quit(1)
		return
	var hero := packed.instantiate()
	root.add_child(hero)
	var players := hero.find_children("*", "AnimationPlayer", true, false)
	var meshes := hero.find_children("*", "MeshInstance3D", true, false)
	var clips: Array[String] = []
	var tracks := 0
	var checks := 0
	if players.size() != 1:
		quit(2)
		return
	var anim := players[0] as AnimationPlayer
	for name in ["Idle","Attack","Stagger","Death","Walk","StrideRun"]:
		if not anim.has_animation(name):
			quit(3)
			return
		clips.append(name)
		var clip := anim.get_animation(name)
		tracks += clip.get_track_count()
		anim.play(name)
		for t in [0.0,clip.length*0.5,clip.length]:
			anim.seek(t,true)
			for mesh in meshes:
				if not (mesh as MeshInstance3D).global_transform.is_finite():
					quit(4)
					return
				checks += 1
		anim.stop()
	print("V95_IMPORT ",JSON.stringify({"meshes":meshes.size(),"clips":clips,"tracks":tracks,"finite_transforms":checks,"sample_times":18}))
	quit(0)
