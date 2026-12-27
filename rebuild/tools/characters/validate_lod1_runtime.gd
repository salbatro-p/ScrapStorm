extends SceneTree
# Isolated Godot import test; near and LOD1 copies in separate test asset directories.
var failures := 0
func check(ok: bool, m: String) -> void:
    if not ok:
        failures += 1
        printerr("FAIL ",m)
func _initialize() -> void:
    call_deferred("run")
func meshes(node: Node, out: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        out.append(node)
    for c in node.get_children():
        meshes(c,out)
func run() -> void:
    for name in ["patrol","erased","beast","rust","silence","zero","captain"]:
        var loaded: PackedScene=load("res://assets/lod1/"+name+".glb")
        var hi: PackedScene=load("res://assets/near/"+name+".glb")
        check(loaded!=null and hi!=null,name+" import")
        if not loaded or not hi:
            continue
        var high:=hi.instantiate()
        var low:=loaded.instantiate()
        root.add_child(high)
        root.add_child(low)
        await process_frame
        var hm: Array[MeshInstance3D]=[]
        var lm: Array[MeshInstance3D]=[]
        meshes(high,hm);meshes(low,lm)
        var high_surfaces:=0
        var low_surfaces:=0
        var emissive_count:=0
        for x in hm:
            high_surfaces+=x.mesh.get_surface_count()
        for x in lm:
            check(x.mesh.get_surface_count()==1,name+" single surface per rigid joint")
            low_surfaces+=x.mesh.get_surface_count()
            var mat: Material=x.mesh.surface_get_material(0)
            check(mat is StandardMaterial3D,name+" PBR surface")
            if mat is StandardMaterial3D:
                var p:StandardMaterial3D=mat
                check(p.vertex_color_use_as_albedo,name+" material vertex color")
                check(p.emission_enabled and p.emission_texture!=null,name+" material emission texture")
                if p.emission_enabled and p.emission_texture!=null:
                    emissive_count+=1
        check(low_surfaces<high_surfaces,name+" actual material surface reduction")
        var aH:AnimationPlayer=high.find_children("*","AnimationPlayer",true,false)[0]
        var aL:AnimationPlayer=low.find_children("*","AnimationPlayer",true,false)[0]
        var th:Node3D=high.find_child("Torso",true,false)
        var tl:Node3D=low.find_child("Torso",true,false)
        for clip in ["Idle","Walk","Attack","Stagger","Death"]:
            check(aH.has_animation(clip) and aL.has_animation(clip),name+" "+clip)
            if not aH.has_animation(clip) or not aL.has_animation(clip):continue
            var len_h:=aH.get_animation(clip).length
            var len_l:=aL.get_animation(clip).length
            check(absf(len_h-len_l)<0.0001,name+" same clip duration "+clip)
            aH.play(clip)
            aL.play(clip)
            for f in [0.0,0.22,0.55,0.87]:
                aH.seek(len_h*f,true)
                aL.seek(len_l*f,true)
                check(th.transform.is_equal_approx(tl.transform),name+" matched actual torso pose "+clip)
        print("LOD1_RUNTIME ",name," surfaces ",high_surfaces," -> ",low_surfaces,"; emissive palette ",emissive_count,"; matched all five clip poses")
        high.queue_free()
        low.queue_free()
        await process_frame
    print("LOD1_RUNTIME_GATE failures=",failures)
    quit(failures)
