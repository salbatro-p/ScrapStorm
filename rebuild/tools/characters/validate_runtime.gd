extends SceneTree
# Run in isolated QA Godot project containing copies of actor GLBs.
var failures := 0
func check(ok: bool, what: String) -> void:
    if not ok:
        failures += 1
        printerr("FAIL " + what)
func _initialize() -> void:
    call_deferred("run")
func all_meshes(n: Node, result: Array[MeshInstance3D]) -> void:
    if n is MeshInstance3D:
        result.append(n)
    for c in n.get_children():
        all_meshes(c, result)
func run() -> void:
    for name in ["hero","nora","zez","patrol","erased","beast","rust","silence","zero","captain"]:
        var resource: PackedScene = load("res://assets/"+name+".glb")
        check(resource != null,name+" import")
        if not resource:
            continue
        var a: Node3D = resource.instantiate()
        root.add_child(a)
        await process_frame
        var m: Array[MeshInstance3D]=[]
        all_meshes(a,m)
        check(m.size()>=4,name+" meshes")
        var combined := AABB()
        var first := true
        for x in m:
            var mesh_bounds := x.global_transform * x.get_aabb()
            if first:
                combined=mesh_bounds
                first=false
            else:
                combined=combined.merge(mesh_bounds)
        check(abs(combined.position.y)<0.05,name+" ground origin")
        check(combined.size.y>0.60 and combined.size.y<4.2,name+" height")
        var anims: Array[Node]=a.find_children("*","AnimationPlayer",true,false)
        check(anims.size()==1,name+" AnimationPlayer")
        if anims.size()==1:
            var ap:AnimationPlayer=anims[0]
            for clip in ["Idle","Walk","Attack","Stagger","Death"]:
                check(ap.has_animation(clip),name+" clip "+clip)
            var torso: Node3D=a.find_child("Torso",true,false)
            var before:=torso.transform
            ap.play("Attack")
            ap.advance(0.44)
            check(not torso.transform.is_equal_approx(before),name+" actual animation pose changed")
            ap.play("Idle")
            ap.advance(0.45)
            check(ap.current_animation=="Idle", name+" idle transition")
        print("GODOT_ACTOR ",name," ",m.size()," mesh nodes, bounds ",combined)
        a.queue_free()
        await process_frame
    print("GODOT_ACTOR_GATE failures=",failures)
    quit(failures)
