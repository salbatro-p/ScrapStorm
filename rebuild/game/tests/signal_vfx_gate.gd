extends SceneTree
const SignalVFX=preload("res://gameplay/signal_vfx.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func check(b:bool,s:String)->void:
 checks+=1;print("CHECK ","PASS " if b else "FAIL ",s)
 if not b:failures+=1
func run()->void:
 var pool:=SignalVFX.new();root.add_child(pool);pool.set_process(false)
 check(pool.get_child_count()==12 and pool.active_count()==0,"bounded initial mesh pool")
 pool.arc(Vector3.ZERO,Vector3(0,0,.01),Color.WHITE)
 check(pool.active_count()==0,"zero-length ray ignored")
 pool.arc(Vector3(1,1,1),Vector3(1,1,-7),Color("#ffd18e"))
 var slot:Dictionary=pool.slots[0];var node:MeshInstance3D=slot.node
 check(pool.active_count()==1 and node.visible and node.mesh.get_surface_count()==1,"single submitted arc mesh")
 var full:Array=node.mesh.surface_get_arrays(0);var full_count:int=full[Mesh.ARRAY_VERTEX].size()
 check(full_count>100 and full_count<2400,"bounded arc vertex budget")
 check(node.mesh.get_aabb().size.z>=7.99 and node.global_position==Vector3(1,1,1),"arc reaches world impact")
 check(full[Mesh.ARRAY_COLOR].size()==full_count,"color for every vertex")
 var valid:=true
 for v:Vector3 in full[Mesh.ARRAY_VERTEX]:
  if not v.is_finite():valid=false
 check(valid,"finite vertices")
 pool._process(0.13)
 check(float(slot.arc.get_shader_parameter("intensity"))<0.5 and float(slot.arc.get_shader_parameter("intensity"))>0.0,"deterministic arc fade")
 pool._process(.13);check(pool.active_count()==0 and not node.visible and node.mesh==null and node.material_override==null,"arc releases transient geometry")
 pool.profile="performance"
 pool.arc(Vector3.ZERO,Vector3(0,6,0),Color.WHITE)
 var low_count:int=pool.slots[0].node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
 check(low_count<full_count and low_count>100,"lower mobile vertex budget")
 var v_ok:=true
 for v:Vector3 in pool.slots[0].node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
  if not v.is_finite():v_ok=false
 check(v_ok,"vertical arc finite")
 pool._process(.3)
 for format in ["pulse","magnet","shield","slow","meteor"]:
  pool.wave(Vector3(1,0,3),4.0,Color.WHITE,format,.7)
  var entry:Dictionary=pool.slots[pool.active_count()-1]
  check(entry.kind==format and int(entry.wave.get_shader_parameter("form"))==int(SignalVFX.FORMS[format]),"unique shader form "+format)
  var support:=float(entry.wave.get_shader_parameter("support_scale"))
  check(support>0.0 and entry.node.scale.is_equal_approx(Vector3(4*support,1,4*support)) and is_equal_approx(entry.node.scale.x/support,4.0) and entry.node.global_position.is_equal_approx(Vector3(1,.14,3)),"world radius and analytically bounded geometry "+format)
 check(pool.active_count()==5,"independent active materials")
 pool._process(.35)
 for i in range(5):check(is_equal_approx(float(pool.slots[i].wave.get_shader_parameter("phase")),.5),"phase "+str(i))
 for i in range(15):pool.wave(Vector3.ZERO,3.0,Color.WHITE,"magnet",.8)
 check(pool.active_count()==12 and pool.get_child_count()==12,"wave saturation bounded")
 pool.arc(Vector3.ZERO,Vector3(0,0,-5),Color.WHITE)
 check(pool.active_count()==12 and pool.slots.any(func(e):return e.kind=="arc"),"higher-priority arc evicts wave")
 for i in range(24):pool.wave(Vector3.ZERO,2.0,Color.WHITE,"pulse",.8)
 check(pool.slots.any(func(e):return e.kind=="arc"),"low-priority flood retains arc")
 pool._process(1.0)
 check(pool.active_count()==0 and pool.slots.all(func(e):return not e.node.visible and e.node.mesh==null),"expiry clears all slots and resources")
 check(pool.get_child_count()==12 and pool.get_children().all(func(e):return e is MeshInstance3D),"pool has no gameplay collision objects")
 pool.queue_free();await process_frame
 print("SIGNAL_VFX_GATE ",checks-failures,"/",checks," full_vertices=",full_count," mobile_vertices=",low_count)
 quit(0 if failures==0 else 1)
