extends SceneTree
var failures:=0
func check(ok:bool,m:String)->void:
    if not ok:
        failures+=1
        printerr("FAIL ",m)
func _initialize()->void:
    call_deferred("run")
func crawl(n:Node, results:Array[Node3D], ms:Array[MeshInstance3D])->void:
    if n is MeshInstance3D:ms.append(n)
    elif n is Node3D:results.append(n)
    for c in n.get_children():crawl(c,results,ms)
func run()->void:
    var scene:PackedScene=load("res://hero_gauntlet.glb")
    check(scene!=null,"import")
    if not scene:quit(1);return
    var a:Node3D=scene.instantiate()
    root.add_child(a)
    await process_frame
    var ms:Array[MeshInstance3D]=[]
    var joints:Array[Node3D]=[]
    crawl(a,joints,ms)
    var b:=AABB()
    var first:=true
    var surfaces:=0
    var glow:=0
    for m in ms:
        var q:=m.global_transform*m.get_aabb()
        if first:b=q;first=false
        else:b=b.merge(q)
        surfaces+=m.mesh.get_surface_count()
        for s in range(m.mesh.get_surface_count()):
            var mat:Material=m.mesh.surface_get_material(s)
            if mat is StandardMaterial3D and mat.emission_enabled:glow+=1
    check(b.size.x>0.24 and b.size.x<0.36 and b.size.y>0.20 and b.size.y<0.33 and b.size.z>0.57 and b.size.z<0.7,"native dimensions")
    check(b.end.z<0.035 and b.position.z<-0.57,"native forward -Z rear origin")
    check(glow>0,"actual amber emissive material imported")
    var aps:Array[Node]=a.find_children("*","AnimationPlayer",true,false)
    check(aps.size()==1,"AnimationPlayer")
    var fingers:Array[Node3D]=[]
    for n in joints:
        if "finger" in n.name.to_lower() and "tip" in n.name.to_lower():fingers.append(n)
    check(fingers.size()==3,"three independent finger tip pivots")
    if aps.size()==1:
        var ap:AnimationPlayer=aps[0]
        for clip in ["Idle","Strike","Magnet","Pulse","Shield"]:
            check(ap.has_animation(clip),"clip "+clip)
        if fingers.size()==3:
            ap.play("Strike")
            ap.seek(ap.get_animation("Strike").length*.5,true)
            var closed:Array[Transform3D]=[]
            for f in fingers:closed.append(f.transform)
            ap.play("Magnet")
            ap.seek(ap.get_animation("Magnet").length*.5,true)
            for i in range(3):check(not fingers[i].transform.is_equal_approx(closed[i]),"actual open vs strike finger motion "+str(i))
    print("FPP_GAUNTLET_NATIVE mesh_nodes=",ms.size()," surfaces=",surfaces," amber_surfaces=",glow," dimensions=",b.size," origin bounds=",b)
    print("FPP_GAUNTLET_GATE failures=",failures)
    quit(failures)
