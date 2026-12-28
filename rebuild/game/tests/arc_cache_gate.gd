extends SceneTree
const Fx=preload("res://gameplay/signal_vfx.gd")
var checks:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1
 if not ok:fails.append(l);print("FAIL ",l)
func active(fx:Node)->Dictionary:
 for s in fx.slots:
  if s.duration>0:return s
 return {}
func run()->void:
 var fx:=Fx.new();fx.profile="performance";root.add_child(fx);fx.set_process(false)
 var dirs:Array[Vector3]=[Vector3(1,0,0),Vector3(-1,.2,.5),Vector3.UP,Vector3.DOWN,Vector3(.2,.8,-1),Vector3(0,0,-1)]
 var lengths:=[1.5,2.1,3.9,5.2,9.1,17.7,30.1,33.9]
 var starts:Array[Vector3]=[Vector3(0,0,0),Vector3(2.4,1.6,-3)]
 for d in dirs:
  for length in lengths:
   for start in starts:
    var end:Vector3=start+d.normalized()*float(length)
    fx.arc(start,end,Color("#ffd58a"));var s:=active(fx);var n:MeshInstance3D=s.node
    var ref_len:float=maxf(2.0,roundf(float(length)*.5)*2.0)
    var actual_length:float=(end-start).length()
    var cached:bool=actual_length>=1.5 and actual_length<=34.0
    var local_end:Vector3=Vector3(0,0,maxf(2.0,roundf(actual_length*.5)*2.0)) if cached else end-start
    check(n.global_position.distance_to(start)<.0001 and (n.global_transform*local_end).distance_to(end)<.001,"exact actual rendered ray endpoints "+str(actual_length)+" cached "+str(cached))
    check(n.global_transform.basis.determinant()>0 and n.global_transform.basis.x.length()> .999 and n.global_transform.basis.y.length()> .999,"non-mirrored orthonormal radial mapping")
    var box:AABB=n.global_transform*n.mesh.get_aabb()
    check(box.grow(.025).has_point(start) and box.grow(.025).has_point(end),"actual mesh bounds contain contact endpoints")
    var arrays:Array=n.mesh.surface_get_arrays(0);var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var c:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
    check(v.size()>100 and v.size()==666 and c.size()==v.size(),"same original mobile triangle/color budget")
    for p in v:check((n.global_transform*p).is_finite(),"finite transformed original mesh vertex")
    fx._process(1.0)
 var ids:Dictionary={};var before_hits:int=fx.cache_hits
 for i in 15:
  fx.arc(Vector3.ZERO,Vector3(0,0,6),Color("#ffac64"));var n:MeshInstance3D=active(fx).node
  ids[n.mesh.get_instance_id()]=true;fx._process(1.0)
 check(ids.size()==3 and fx.cache_hits-before_hits==12,"three different original cached variants and 12 real reuses")
 # Deliberately thrash color/length combinations beyond the cap.
 for i in 280:
  var tint:=Color.from_hsv(float(i)/281.0,.8,.95);fx.arc(Vector3.ZERO,Vector3(2+float(i%29),.5,0),tint);fx._process(1.0)
  check(fx.arc_mesh_cache.size()<=Fx.ARC_CACHE_LIMIT and fx.arc_variant_cursor.size()<=Fx.ARC_CACHE_LIMIT,"long-session capacity bound")
 check(fx.active_count()==0 and fx.slots.all(func(s):return s.node.mesh==null),"expiry clears active mesh references")
 var cached_size:int=fx.arc_mesh_cache.size();fx.profile="quality";var h:int=fx.cache_hits;var m:int=fx.cache_misses
 fx.arc(Vector3.ZERO,Vector3(0,5,0),Color.WHITE);var q:MeshInstance3D=active(fx).node
 check(q.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==924 and q.global_transform.basis.is_equal_approx(Basis.IDENTITY) and fx.cache_hits==h and fx.cache_misses==m,"quality untouched direct geometric generation")
 fx._process(1.0);fx.profile="performance";fx.arc(Vector3.ZERO,Vector3(0,0,.5),Color.WHITE);var c:MeshInstance3D=active(fx).node
 check(c.global_transform.basis.is_equal_approx(Basis.IDENTITY) and fx.cache_hits==h and fx.cache_misses==m and fx.arc_mesh_cache.size()==cached_size,"close contact arc retains exact original scale without cache")
 var approx_bytes:=0
 for row in fx.arc_mesh_cache.values():
  var arrays:Array=row.mesh.surface_get_arrays(0);approx_bytes+=arrays[Mesh.ARRAY_VERTEX].size()*12+arrays[Mesh.ARRAY_COLOR].size()*16
 print("ARC_CACHE_GATE ",checks-fails.size(),"/",checks," failures=",JSON.stringify(fails)," entries=",fx.arc_mesh_cache.size()," estimated CPU vertex+color bytes=",approx_bytes)
 fx.queue_free();await process_frame;quit(1 if fails else 0)
