extends Node
const World=preload("res://world/world.gd")
var world
var system
var camera:Camera3D
var busy:=false
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func tick(n:int)->void:
 for i in n:await get_tree().physics_frame
func _ready()->void:
 get_viewport().scaling_3d_scale=.65
 get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 world=World.new();world.graphics_profile="performance";add_child(world)
 world.build_sector(8,false,false,false,true)
 system=world.inertia_system
 camera=Camera3D.new();camera.fov=72;camera.far=160;add_child(camera);camera.make_current()
 await tick(4)
 # Real rendering backend reads exact transforms. DUMMY headless accessor is
 # not evidence (the original headless probe returns identity).
 if "_deck_status_batches" in system:
  var errors:Array[String]=[];var count:=0
  for id:String in system.bridges:
   var batch:MultiMeshInstance3D=system._deck_status_batches[id];var trim:Array=system._deck_status_meshes[id]
   for i in trim.size():
    var t:Transform3D=batch.multimesh.get_instance_transform(i)
    var box:Vector3=(trim[i].mesh as BoxMesh).size
    if t.origin.distance_to(trim[i].position)>.00001 or t.basis.get_scale().distance_to(box)>.00001:errors.append(id+str(i)+" "+str(t))
    var a:AABB=trim[i].transform * trim[i].mesh.get_aabb();var b:AABB=t * batch.multimesh.mesh.get_aabb()
    if a.position.distance_to(b.position)>.00001 or a.size.distance_to(b.size)>.00001:errors.append(id+str(i)+" bounds")
    count+=2
  print("TRIM_RENDERER_WITNESS ",JSON.stringify({"checks":count,"failed":errors}))
  if not errors.is_empty():push_error("Actual rendered instance bounds mismatch");return
 await select(0)
func pct(rows:Array[float],p:float)->float:
 return rows[clampi(ceili(rows.size()*p)-1,0,rows.size()-1)]
func hold(id:String)->bool:
 system.set_physics_process(true)
 if system.held_id==id:system.set_physics_process(false);return true
 for i in range(1400):
  if system.held_id.is_empty() and system.aligned(id):
   if system.try_anchor(id):system.set_physics_process(false);await tick(2);return true
  await get_tree().physics_frame
 return false
func select(i:int)->void:
 if busy:return
 busy=true
 var id:String="intake" if i<2 or i==4 else "return"
 if not await hold(id):push_error("real bridge alignment fixture failed");return
 var mode:="quality" if i>=4 else "performance"
 world.set_graphics_profile(mode)
 get_viewport().scaling_3d_scale=1.0 if mode=="quality" else .65
 var z:float=18.8 if id=="intake" else -12.2
 camera.global_position=Vector3(0,2.3,z) if i%2==0 else Vector3(6.0,4.0,z+2)
 camera.look_at(Vector3(0,0.85,z-9.2),Vector3.UP)
 await frames(14)
 var rows:Array[float]=[];var prev:=Time.get_ticks_usec()
 for j in range(42):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();rows.append((now-prev)/1000.0);prev=now
 rows.sort()
 print("PROFILE_STAGE ",i," ",JSON.stringify({"stage":i,"mode":mode,"bridge":id,"held":system.held_id,"body":str(system.bridges[id].body.global_position),"p50_ms":pct(rows,.5),"p95_ms":pct(rows,.95),"p99_ms":pct(rows,.99),"max_ms":rows.back(),"samples":rows.size(),"over100":rows.filter(func(x):return x>100.0).size(),"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_5:select(e.physical_keycode-KEY_0)
