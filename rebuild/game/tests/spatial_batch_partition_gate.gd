extends SceneTree
const World=preload("res://world/world.gd")
const Partition=preload("res://world/spatial_batch_partition.gd")
var checks:=0;var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func signature(w:Node)->Array[String]:
 var out:Array[String]=[]
 for node:MultiMeshInstance3D in w._render_batch_nodes:
  var m:=node.multimesh
  var mesh:=m.mesh.get_instance_id()
  for i in m.instance_count:
   out.append("%d|%s|%s"%[mesh,str(m.get_instance_transform(i)),str(m.get_instance_color(i)) if m.use_colors else "-"])
 out.sort();return out
func colliders(w:Node)->Array[String]:
 var out:Array[String]=[]
 for c:CollisionShape3D in w.find_children("*","CollisionShape3D",true,false):
  if c.shape:out.append(str(c.global_transform)+"|"+str(c.shape.get_class())+"|"+str(c.shape.get_debug_mesh().get_aabb()))
 out.sort();return out
func source_signature(w:Node)->Array[String]:
 var out:Array[String]=[]
 for key in w._batches:
  var rec:Dictionary=w._batches[key]
  for t:Transform3D in rec.transforms:out.append(str(key)+"|"+str(t))
 out.sort();return out
func source_partition_checks(w:Node)->bool:
 var groups:Dictionary={}
 for key in w._batches:
  var rec:Dictionary=w._batches[key];var mat:StandardMaterial3D=rec.material
  if mat.cull_mode==BaseMaterial3D.CULL_DISABLED:continue
  var k:=str(key).get_slice(":",0)+(":glow" if mat.emission_enabled else ":opaque")
  if not groups.has(k):groups[k]={"mesh":rec.mesh,"transforms":[]}
  groups[k].transforms.append_array(rec.transforms)
 for key in groups:
  var rec:Dictionary=groups[key];var expected:Array=rec.transforms
  var mesh:Mesh=w._performance_mesh(key,rec.mesh)
  var parts:=Partition.cells(mesh,expected)
  if parts.is_empty():continue
  var seen:Dictionary={}
  for indices in parts.values():
   for i in indices:
    if i<0 or i>=expected.size() or seen.has(i):return false
    seen[i]=true
  if seen.size()!=expected.size():return false
 return true
func run()->void:
 var w:=World.new();root.add_child(w);w.graphics_profile="performance";w.experimental_spatial_batches=false;w.build_sector(5);await process_frame
 var old:=source_signature(w);var col:=colliders(w);var before:int=w._render_batch_nodes.size()
 var actual_renderer:=DisplayServer.get_name()!="headless"
 var rendered:Array[String]=[]
 if actual_renderer:rendered=signature(w)
 check(before==19 and old.size()==1028,"original geometry and batch budget by default")
 var start:=Time.get_ticks_usec();w.set_spatial_batch_experiment(true);await process_frame;var elapsed:=Time.get_ticks_usec()-start
 check(w._render_batch_nodes.size()==141,"actual 32m partition matches diagnostic grouping")
 check(source_signature(w)==old and source_partition_checks(w),"all source transforms unchanged; exactly-once input partition")
 if actual_renderer:check(signature(w)==rendered,"actual renderer mesh transforms and colors preserved")
 else:print("SKIP_DUMMY_RENDERER: get_instance_transform and get_aabb are unavailable in headless; raster/readback gate required")
 check(colliders(w)==col,"all physical colliders unchanged")
 if actual_renderer:
  var bounds_ok:=true
  await RenderingServer.frame_post_draw
  for n:MultiMeshInstance3D in w._render_batch_nodes:
   var m:=n.multimesh
   var a:=m.get_aabb().grow(.015)
   for i in m.instance_count:
    if not a.encloses(m.get_instance_transform(i)*m.mesh.get_aabb()):bounds_ok=false
  check(bounds_ok,"real MultiMesh AABBs enclose every submitted mesh")
 check(w.build_report.render_batches==141,"actual render report not hidden")
 w.set_spatial_batch_experiment(false);await process_frame
 check(source_signature(w)==old and w._render_batch_nodes.size()==before,"disable restores exact previous batches")
 for sector in [0,1,2,3,4,6]:
  w.build_sector(sector);await process_frame
  var initial:int=w._render_batch_nodes.size();var sig:=source_signature(w);w.set_spatial_batch_experiment(true);await process_frame
  check(w._render_batch_nodes.size()==initial and source_signature(w)==sig,"untested sector unchanged "+str(sector))
  w.set_spatial_batch_experiment(false)
 w.build_sector(5);w.set_spatial_batch_experiment(true);await process_frame
 w.set_graphics_profile("quality");await process_frame
 check(w._render_batch_nodes.size()==46,"Quality uses original authored batches")
 w.set_graphics_profile("performance");await process_frame
 check(w._render_batch_nodes.size()==141 and source_signature(w).size()==1028,"explicit experiment survives profile round trip")
 print("SPATIAL_PARTITION_GATE ",checks-fails,"/",checks," reconfigure_usec=",elapsed," default=",before," experiment=141")
 w.queue_free();await process_frame;quit(1 if fails else 0)
