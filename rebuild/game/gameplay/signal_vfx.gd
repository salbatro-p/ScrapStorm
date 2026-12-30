extends Node3D
## Original bounded effect compositor. No collision/gameplay modifications.
## One pooled mesh submission per arc or wave; all filament layers share a surface.
const RIBBON=preload("res://assets/effects/spark_ribbon.gdshader")
const WAVE=preload("res://assets/effects/signal_wave.gdshader")
const WAVE_MOBILE=preload("res://assets/effects/signal_wave_mobile.gdshader")
const CAPACITY:=12
const FORMS:={"pulse":0,"magnet":1,"shield":2,"slow":3,"meteor":4}
var profile:="balanced"
var slots:Array[Dictionary]=[]
var sequence:=0
var rng:=RandomNumberGenerator.new()
var plane:PlaneMesh
var wave_disk:ArrayMesh
const WAVE_DISK_SIDES:=32
## Performance-only bounded cache of original procedural arc variants.
## Exact impact point is retained by a longitudinal transform, no gameplay ray changes.
const ARC_CACHE_LIMIT:=36
const ARC_VARIANTS:=3
var arc_mesh_cache:Dictionary={}
var arc_variant_cursor:Dictionary={}
var cache_hits:=0
var cache_misses:=0
var cache_sequence:=0

func _ready()->void:
 rng.seed=0x73F12
 plane=PlaneMesh.new()
 plane.size=Vector2(2,2)
 wave_disk=_make_wave_disk()
 for i in range(CAPACITY):
  var mesh:=MeshInstance3D.new()
  mesh.name="SignalBurst_%02d"%i
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mesh.hide();add_child(mesh)
  var arc_mat:=ShaderMaterial.new();arc_mat.shader=RIBBON
  var wave_mat:=ShaderMaterial.new();wave_mat.shader=WAVE
  slots.append({"node":mesh,"arc":arc_mat,"wave":wave_mat,"duration":0.0,"elapsed":0.0,"kind":"","priority":0,"sequence":0})

func _make_wave_disk()->ArrayMesh:
 # Circumscribe the shader's unit alpha support. Every pixel with nonzero
 # alpha in ANY form remains inside the polygon; transparent square corners
 # no longer invoke the fragment shader. UV basis exactly matches PlaneMesh.
 var r:=1.0/cos(PI/float(WAVE_DISK_SIDES))
 var vertices:=PackedVector3Array([Vector3.ZERO]);var uv:=PackedVector2Array([Vector2(.5,.5)])
 var normals:=PackedVector3Array([Vector3.UP]);var indices:=PackedInt32Array()
 for i in WAVE_DISK_SIDES:
  var a:=TAU*float(i)/float(WAVE_DISK_SIDES)
  var p:=Vector3(r*cos(a),0,r*sin(a));vertices.append(p);uv.append(Vector2(p.x*.5+.5,p.z*.5+.5));normals.append(Vector3.UP)
  indices.append(0);indices.append(i+1);indices.append((i+1)%WAVE_DISK_SIDES+1)
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_INDEX]=indices
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh

func _take(priority:int)->Dictionary:
 var best:=INF
 var chosen:Dictionary={}
 for entry in slots:
  if entry.duration<=0.0:
   chosen=entry;break
  if int(entry.priority)>priority:continue
  # Prefer evicting old, lower-priority embellishments before the player arc.
  var score:=float(entry.priority)*1000000.0+float(entry.sequence)
  if score<best:best=score;chosen=entry
 if chosen.is_empty():return chosen
 sequence+=1
 chosen.sequence=sequence;chosen.priority=priority;chosen.elapsed=0.0
 chosen.erase("follow");chosen.erase("follow_endpoint");chosen.erase("follow_reference")
 return chosen

func _tube(st:SurfaceTool,a:Vector3,b:Vector3,r_a:float,r_b:float,c_a:Color,c_b:Color,sides:int=5)->void:
 var d:Vector3=b-a
 if d.length_squared()<0.0000001:return
 var axis:=d.normalized()
 var side:=axis.cross(Vector3.UP).normalized() if absf(axis.dot(Vector3.UP))<0.96 else axis.cross(Vector3.RIGHT).normalized()
 var up:=axis.cross(side).normalized()
 for i in range(sides):
  var t0:=TAU*float(i)/float(sides);var t1:=TAU*float(i+1)/float(sides)
  var n0:=cos(t0)*side+sin(t0)*up;var n1:=cos(t1)*side+sin(t1)*up
  var a0:=a+n0*r_a;var a1:=a+n1*r_a
  var b0:=b+n0*r_b;var b1:=b+n1*r_b
  for pair in [[a0,c_a],[b0,c_b],[b1,c_b],[a0,c_a],[b1,c_b],[a1,c_a]]:
   st.set_color(pair[1]);st.add_vertex(pair[0])

func _path(st:SurfaceTool,points:Array[Vector3],radius:float,col:Color,halo:bool=false)->void:
 for i in range(points.size()-1):
  var taper:=1.0-0.36*float(i)/float(points.size()-1)
  _tube(st,points[i],points[i+1],radius*taper,radius*(taper-0.04),col,col,4 if halo else 5)

func _build_arc_mesh(delta:Vector3,color:Color,cast_style:bool=false)->ArrayMesh:
 var length:=delta.length()
 var axis:=delta/length
 var side:=axis.cross(Vector3.UP).normalized() if absf(axis.dot(Vector3.UP))<0.95 else axis.cross(Vector3.RIGHT).normalized()
 var up:=axis.cross(side).normalized()
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var pts:Array[Vector3]=[Vector3.ZERO]
 var segments:=7
 for i in range(1,segments):
  var t:=float(i)/float(segments)
  var width:=minf(0.44 if cast_style else 0.22,length*0.075)*sin(t*PI)
  pts.append(delta*t+side*rng.randf_range(-width,width)+up*rng.randf_range(-width*.6,width*.6))
 pts.append(delta)
 # Colored corona, copper/electric spine, and a tapered ivory-hot needle.
 _path(st,pts,0.10,Color(color,0.14),true)
 _path(st,pts,0.040,Color(color,0.82))
 var main:Array[Vector3]=[Vector3.ZERO,delta]
 _path(st,pts if cast_style else main,0.022 if cast_style else 0.026,Color(1.0,.89,.64,.85) if cast_style else Color(1.0,0.98,0.88,0.9))
 var branches:=1 if profile=="performance" else 2
 for branch in range(branches):
  var branch_path:Array[Vector3]=[Vector3.ZERO]
  var sign_:=1.0 if branch==0 else -1.0
  for i in range(1,5):
   var t:=float(i)/5.0
   var width:=minf(0.34,length*.13)*sin(PI*t)
   branch_path.append(delta*t+side*(width*sign_+rng.randf_range(-.09,.09))+up*rng.randf_range(-width*.8,width*.8))
  branch_path.append(delta)
  _path(st,branch_path,0.016,Color(color,0.68))
 # Directional impact streaks flow back from the contact instead of passing through it.
 var sparks:=6 if profile=="performance" else 12
 for i in range(sparks):
  var direction:=(-axis*0.55+side*rng.randf_range(-1.0,1.0)+up*rng.randf_range(-1.0,1.0)).normalized()
  var start:=delta+direction*0.045
  var end:=delta+direction*rng.randf_range(.18,.62)
  _tube(st,start,end,0.019,0.003,Color(1.0,0.92,.68,.88),Color(color,.32),3)
 return st.commit()

func _arc_cached(length:float,color:Color,cast_style:bool=false)->Dictionary:
 # Quantize only the longitudinal reference; the actual transform reaches b
 # exactly. Close-range arcs retain their original width and spark scale.
 var reference:float=maxf(2.0,roundf(length*.5)*2.0)
 var family:="%s:%d%s"%[str(color),int(reference),":cast" if cast_style else ""]
 var variant:int=int(arc_variant_cursor.get(family,0))%ARC_VARIANTS
 # Bounded family history as well as mesh storage; no long-session growth.
 if not arc_variant_cursor.has(family) and arc_variant_cursor.size()>=ARC_CACHE_LIMIT:arc_variant_cursor.erase(arc_variant_cursor.keys()[0])
 arc_variant_cursor[family]=variant+1
 var key:=family+":"+str(variant)
 cache_sequence+=1
 if arc_mesh_cache.has(key):
  cache_hits+=1;arc_mesh_cache[key].used=cache_sequence
  return {"mesh":arc_mesh_cache[key].mesh,"reference":reference}
 cache_misses+=1
 var mesh:=_build_arc_mesh(Vector3(0,0,reference),color,cast_style)
 if arc_mesh_cache.size()>=ARC_CACHE_LIMIT:
  var oldest:="";var age:=INF
  for existing in arc_mesh_cache:
   if float(arc_mesh_cache[existing].used)<age:age=float(arc_mesh_cache[existing].used);oldest=existing
  if not oldest.is_empty():arc_mesh_cache.erase(oldest)
 arc_mesh_cache[key]={"mesh":mesh,"used":cache_sequence}
 return {"mesh":mesh,"reference":reference}

func arc(a:Vector3,b:Vector3,color:Color)->void:
 var delta:=b-a
 var length:=delta.length()
 if length<0.10:return
 var slot:=_take(3)
 if slot.is_empty():return
 var node:MeshInstance3D=slot.node
 if profile=="performance" and length>=1.5 and length<=34.0:
  var entry:=_arc_cached(length,color)
  var axis:=delta/length
  var side:=axis.cross(Vector3.UP).normalized() if absf(axis.dot(Vector3.UP))<.95 else axis.cross(Vector3.RIGHT).normalized()
  var up:=axis.cross(side).normalized()
  # Basis columns map the original +Z reference and its two radial axes.
  node.global_transform=Transform3D(Basis(-side,-up,axis*(length/float(entry.reference))),a)
  node.mesh=entry.mesh
 else:
  node.global_transform=Transform3D(Basis.IDENTITY,a)
  node.mesh=_build_arc_mesh(delta,color)
 node.material_override=slot.arc
 slot.arc.set_shader_parameter("intensity",1.0)
 slot.kind="arc";slot.duration=0.25;node.show()

## A third-person electrical discharge follows the visible palm throughout its
## short life. Same pooled mesh and contact endpoint; no additional damage ray.
func follow_arc(origin:Callable,b:Vector3,color:Color)->void:
 if not origin.is_valid():return
 var a:Vector3=origin.call()
 var length:=a.distance_to(b)
 if length<.10:return
 var slot:=_take(3)
 if slot.is_empty():return
 var ref:=length
 if profile=="performance" and length>=1.5 and length<=34.0:
  var entry:=_arc_cached(length,color,true);slot.node.mesh=entry.mesh;ref=float(entry.reference)
 else:slot.node.mesh=_build_arc_mesh(Vector3(0,0,length),color,true)
 slot.follow=origin;slot.follow_endpoint=b;slot.follow_reference=ref
 slot.node.material_override=slot.arc
 slot.arc.set_shader_parameter("intensity",1.0)
 slot.kind="arc";slot.duration=.38
 _update_follow_arc(slot);slot.node.show()

func _update_follow_arc(slot:Dictionary)->void:
 var origin:Callable=slot.follow
 if not origin.is_valid():return
 var a:Vector3=origin.call();var b:Vector3=slot.follow_endpoint
 var delta:=b-a;var length:=delta.length()
 if length<.10:return
 var axis:=delta/length
 var side:=axis.cross(Vector3.UP).normalized() if absf(axis.dot(Vector3.UP))<.95 else axis.cross(Vector3.RIGHT).normalized()
 var up:=axis.cross(side).normalized()
 slot.node.global_transform=Transform3D(Basis(-side*1.38,-up*1.38,axis*(length/float(slot.follow_reference))),a)

func wave(at:Vector3,radius:float,color:Color,form:String,duration:float)->void:
 if radius<=0.0 or duration<=0.0 or not FORMS.has(form):return
 var slot:=_take(2)
 if slot.is_empty():return
 var node:MeshInstance3D=slot.node
 node.global_transform=Transform3D(Basis.IDENTITY.scaled(Vector3(radius,1,radius)),at+Vector3.UP*0.14)
 var optimized:=profile=="performance"
 slot.wave_optimized=optimized;slot.wave_radius=radius;slot.wave_origin=at+Vector3.UP*.14
 var shader:=WAVE_MOBILE if optimized else WAVE
 if slot.wave.shader!=shader:slot.wave.shader=shader
 node.mesh=wave_disk if optimized else plane;node.material_override=slot.wave
 slot.wave.set_shader_parameter("tint",color);slot.wave.set_shader_parameter("phase",0.0);slot.wave.set_shader_parameter("form",FORMS[form])
 slot.kind=form;slot.duration=duration
 if optimized:_update_wave_support(slot,0.0)
 node.show()

## All original alpha terms are zero past front + .092. Meteor's largest
## jagged core bound is .025+.018+.048=.091. The shield hex has d>=raw d.
## Keep .094 as conservative margin; circumscribed disk encloses the radius.
static func wave_support(form:String,t:float)->float:
 t=clampf(t,0.0,1.0)
 var front:=.13+.81*(1.0-pow(1.0-t,2.3))
 match form:
  "magnet":front=.95-.71*t
  "shield":front=.45+.40*smoothstep(0.0,.32,t)
  "slow":front=.82
 return minf(1.0,front+.094)
func _update_wave_support(slot:Dictionary,t:float)->void:
 var support:=wave_support(str(slot.kind),t)
 var r:=float(slot.wave_radius)*support
 var at:Vector3=slot.wave_origin
 slot.node.global_transform=Transform3D(Basis.IDENTITY.scaled(Vector3(r,1,r)),at)
 slot.wave.set_shader_parameter("support_scale",support)

func active_count()->int:
 var count:=0
 for slot in slots:
  if slot.duration>0.0:count+=1
 return count

func _process(dt:float)->void:
 for slot in slots:
  if slot.duration<=0.0:continue
  slot.elapsed+=dt
  var t:=clampf(float(slot.elapsed)/float(slot.duration),0.0,1.0)
  if t>=1.0:
   slot.duration=0.0;slot.kind="";slot.node.hide();slot.node.mesh=null;slot.node.material_override=null
   slot.erase("follow");slot.erase("follow_endpoint");slot.erase("follow_reference")
   continue
  if slot.kind=="arc":
   if slot.has("follow"):_update_follow_arc(slot)
   slot.arc.set_shader_parameter("intensity",1.0-smoothstep(.25,1.,t) if slot.has("follow") else pow(1.0-t,1.6))
  else:
   if bool(slot.get("wave_optimized",false)):_update_wave_support(slot,t)
   slot.wave.set_shader_parameter("phase",t)
