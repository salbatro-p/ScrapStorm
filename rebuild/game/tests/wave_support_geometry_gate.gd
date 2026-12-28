extends SceneTree
const SignalVFX=preload("res://gameplay/signal_vfx.gd")
var count:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:count+=1;print("CHECK ","PASS " if ok else "FAIL ",l);if not ok:fails.append(l)
func run()->void:
 var vfx:=SignalVFX.new();root.add_child(vfx);await process_frame
 var arrays:=vfx.wave_disk.surface_get_arrays(0);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 check(vertices.size()==33 and indices.size()==96,"one mesh, 32 triangles")
 var parity:=true
 for i in vertices.size():
  if uv[i].distance_to(Vector2(vertices[i].x*.5+.5,vertices[i].z*.5+.5))>.000001:parity=false
 check(parity,"actual disk UV equals plane interpolation")
 var min_edge:=INF;var area:=0.0
 for i in range(1,33):
  var p:=vertices[i];var q:=vertices[i%32+1]
  min_edge=minf(min_edge,p.cross(q).length()/p.distance_to(q));area+=p.cross(q).length()*.5
 check(min_edge>=1.0-.000001,"circumscribed polygon encloses entire shader alpha support")
 check(area<3.20 and area>PI,"geometric transparent corner coverage reduction >20%")
 for profile in ["performance","balanced","quality"]:
  vfx.profile=profile
  for form in SignalVFX.FORMS:
   vfx.wave(Vector3(1,0,3),8.0,Color.WHITE,form,.6)
   var slot:Dictionary=vfx.slots[0];check(slot.node.mesh==(vfx.wave_disk if profile=="performance" else vfx.plane),profile+" actual form "+form)
   check(slot.node.global_position.distance_to(Vector3(1,.14,3))<.001,"same actual world center")
   for phase in [0.0,.25,.5,.75,.99]:
    if profile=="performance":
     vfx._update_wave_support(slot,phase)
     var support:=SignalVFX.wave_support(form,phase)
     check(is_equal_approx(slot.node.global_transform.basis.get_scale().x,8*support) and is_equal_approx(float(slot.wave.get_shader_parameter("support_scale")),support),"scaled geometry / exact original UV radius "+form)
    else:check(is_equal_approx(slot.node.global_transform.basis.get_scale().x,8),"unchanged high-quality actual radius")
   vfx._process(.7)
 print("WAVE_SUPPORT_GATE ",count-fails.size(),"/",count," plane_area=4 disk_area=",area," removed_pct=",(1-area/4)*100," failures=",JSON.stringify(fails))
 vfx.queue_free();await process_frame;quit(1 if fails else 0)
