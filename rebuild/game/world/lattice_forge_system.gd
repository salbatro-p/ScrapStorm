extends Node3D
## Physical, authored construction sockets. The preview never carries a
## collider. A structure commits only after a fresh clearance query and
## the following physics tick; the visible safety rail stays until then.
signal built(id:String)
signal rejected(id:String)
const BUILD_SECONDS:=1.10
var specs:Dictionary={}
var structures:Dictionary={}
var barriers:Dictionary={}
var states:Dictionary={}
var graphics_profile:="balanced"

func setup(data:Array,restored:bool,quality:String)->void:
 graphics_profile=quality
 for spec:Dictionary in data:
  var id:=str(spec.id)
  specs[id]=spec.duplicate(true);states[id]="empty"
  if str(spec.type)=="span":
   if restored:_create_structure(id,true)
   else:_create_barriers(id)

func _material(color:Color,metal:=.25)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=color;m.metallic=metal;m.roughness=.69
 if graphics_profile=="performance":m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX;m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 return m

func _mesh(parent:Node3D,position_:Vector3,size:Vector3,material:Material)->MeshInstance3D:
 var box:=BoxMesh.new();box.size=size
 var n:=MeshInstance3D.new();n.mesh=box;n.material_override=material;n.position=position_
 if graphics_profile=="performance":n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(n);return n

func _pack_visual(parent:Node3D)->void:
 # One instanced batch per material, regardless of panel count. Geometry and
 # transforms stay identical; colliders are separate nodes and untouched.
 var groups:Dictionary={}
 for n in parent.get_children():
  if not n is MeshInstance3D or not n.mesh is BoxMesh:continue
  var m:Material=n.material_override
  var key:=m.get_instance_id()
  if not groups.has(key):groups[key]={"material":m,"transforms":[]}
  var x:Transform3D=n.transform
  x.basis=x.basis.scaled_local(n.mesh.size)
  groups[key].transforms.append(x)
  parent.remove_child(n);n.queue_free()
 var unit:=BoxMesh.new();unit.size=Vector3.ONE
 for key in groups:
  var row:Dictionary=groups[key]
  var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=unit;multi.instance_count=row.transforms.size()
  for i in row.transforms.size():multi.set_instance_transform(i,row.transforms[i])
  var n:=MultiMeshInstance3D.new();n.multimesh=multi;n.material_override=row.material
  if graphics_profile=="performance":n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(n)

func _shape(parent:StaticBody3D,position_:Vector3,size:Vector3,disabled:bool)->CollisionShape3D:
 var b:=BoxShape3D.new();b.size=size
 var n:=CollisionShape3D.new();n.shape=b;n.position=position_;n.disabled=disabled
 parent.add_child(n);return n

func _create_barriers(id:String)->void:
 var spec:Dictionary=specs[id];var result:Array[StaticBody3D]=[]
 var steel:=_material(Color("#6b5544"));var warning:=_material(Color("#f1b35b"),.15)
 for p:Vector3 in spec.gates:
  var body:=StaticBody3D.new();body.name="UnbuiltSafetyRail_"+id
  body.position=p;body.collision_layer=1;body.collision_mask=0
  add_child(body)
  var dim:=Vector3(5.4,1.52,.38)
  _shape(body,Vector3.ZERO,dim,false)
  # Safety gate reads as a physical railing, with clear view of the
  # reconstruction behind it. The closed volume remains collision-solid.
  for i in range(5):
   var at:=Vector3(-2.1+i*1.05,0,0)
   _mesh(body,at,Vector3(.15,1.46,.28),steel)
   _mesh(body,at+Vector3(0,.52,.18),Vector3(.24,.22,.08),warning)
  for y in [-.50,.12,.66]:
   _mesh(body,Vector3(0,y,0),Vector3(5.4,.15,.25),steel)
  var field:=StandardMaterial3D.new();field.albedo_color=Color(.22,.65,.54,.20);field.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;field.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  _mesh(body,Vector3(0,0,.08),Vector3(5.36,1.36,.04),field)
  _pack_visual(body)
  result.append(body)
 barriers[id]=result

func _create_structure(id:String,finished:bool)->void:
 var spec:Dictionary=specs[id];var bridge:=str(spec.type)=="span"
 var dim:Vector3=spec.size
 var base:=StaticBody3D.new();base.name="Lattice_"+id;base.position=spec.center
 base.collision_layer=1;base.collision_mask=0;add_child(base)
 var solid:Array[CollisionShape3D]=[_shape(base,Vector3.ZERO,dim,not finished)]
 var visual:=Node3D.new();visual.name="LatticeGeometry";base.add_child(visual)
 var ceramic:=_material(Color("#45625e"));var edging:=_material(Color("#a39c73"),.55)
 var matte:=_material(Color("#263d41"));var glow:=_material(Color("#7fdeac"),.0)
 glow.emission_enabled=true;glow.emission=Color("#7fdeac");glow.emission_energy_multiplier=.18
 _mesh(visual,Vector3.ZERO,dim,ceramic)
 if bridge:
  # Continuous physical slab, patterned wear and structural steel at its edges.
  for i in range(10):
   var z:=-dim.z*.5+dim.z*(float(i)+.5)/10.0
   _mesh(visual,Vector3(0,dim.y*.5+.013,z),Vector3(dim.x-.28,.026,.055),matte)
  for side in [-1,1]:
   var x:float=float(side)*(dim.x*.5-.12)
   _mesh(visual,Vector3(x,.65,0),Vector3(.22,1.18,dim.z),edging)
   solid.append(_shape(base,Vector3(x,.65,0),Vector3(.22,1.18,dim.z),not finished))
   _mesh(visual,Vector3(side*(dim.x*.5-.28),dim.y*.5+.027,0),Vector3(.065,.054,dim.z-.20),glow)
   for i in range(4):
    var z:=-dim.z*.5+dim.z*(i+.5)/4.0
    _mesh(visual,Vector3(x,.96,z),Vector3(.37,.48,.23),matte)
 else:
  for i in range(5):
   var x:=-dim.x*.5+dim.x*(i+.5)/5.0
   _mesh(visual,Vector3(x,-.1,dim.z*.5+.02),Vector3(.045,dim.y-.20,.04),glow)
  _mesh(visual,Vector3(0,dim.y*.5-.09,0),Vector3(dim.x+.16,.18,dim.z+.18),edging)
  for side in [-1,1]:
   _mesh(visual,Vector3(side*(dim.x*.5-.12),0,0),Vector3(.24,dim.y,.77),matte)
 _pack_visual(visual)
 var projection:Node3D=null
 if not finished:
  projection=Node3D.new();projection.name="AssemblyProjection";base.add_child(projection)
  var flare:=StandardMaterial3D.new();flare.albedo_color=Color(.42,.91,.77,.50);flare.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;flare.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  if bridge:
   for i in range(9):
    var z:=-dim.z*.5+dim.z*(i+.5)/9.0
    for side in [-1,1]:_mesh(projection,Vector3(side*(dim.x*.5-.22),.84,z),Vector3(.042,1.65,.042),flare)
    _mesh(projection,Vector3(0,1.62,z),Vector3(dim.x-.42,.035,.035),flare)
  else:
   for i in range(5):_mesh(projection,Vector3(-dim.x*.5+dim.x*(i+.5)/5.0,0,.4),Vector3(.04,dim.y,.04),flare)
  _pack_visual(projection)
 visual.scale=Vector3.ONE if finished else (Vector3(1,1,.03) if bridge else Vector3(1,.03,1))
 structures[id]={"body":base,"visual":visual,"solid":solid,"projection":projection,"elapsed":BUILD_SECONDS if finished else 0.0,"settle":0}
 states[id]="ready" if finished else "building"

func set_profile(profile:String)->void:
 graphics_profile=profile
 var low:=profile=="performance"
 for node in find_children("*","MultiMeshInstance3D",true,false):
  var visual:=node as MultiMeshInstance3D
  var m:StandardMaterial3D=visual.material_override
  if m==null:continue
  visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  if m.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED:m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
  m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if low else BaseMaterial3D.SPECULAR_SCHLICK_GGX

func _clear(id:String)->bool:
 var spec:Dictionary=specs[id];var dim:Vector3=spec.size
 var box:=BoxShape3D.new();box.size=dim+Vector3(.04,.12,.04)
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=box;q.collision_mask=2|4|8
 q.transform=Transform3D(Basis.IDENTITY,Vector3(spec.center))
 q.collide_with_bodies=true;q.collide_with_areas=false
 return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func request(id:String)->String:
 if not specs.has(id):return "invalid"
 if states.get(id)!="empty":return str(states.get(id))
 if not _clear(id):return "occupied"
 _create_structure(id,false)
 return "started"

func status(id:String)->String:return str(states.get(id,"invalid"))
func is_ready(id:String)->bool:return status(id)=="ready"

func _remove_barriers(id:String)->void:
 for body in barriers.get(id,[]):
  if is_instance_valid(body):body.queue_free()
 barriers.erase(id)

func _physics_process(dt:float)->void:
 for id in structures.keys():
  var rec:Dictionary=structures[id]
  if states[id]=="building":
   rec.elapsed=minf(BUILD_SECONDS,float(rec.elapsed)+dt)
   var fraction:=smoothstep(0.0,BUILD_SECONDS,float(rec.elapsed))
   if is_instance_valid(rec.projection):rec.projection.scale=Vector3(1,1,maxf(.03,fraction)) if specs[id].type=="span" else Vector3(1,maxf(.03,fraction),1)
   rec.visual.scale=Vector3(1,1,maxf(.03,fraction)) if specs[id].type=="span" else Vector3(1,maxf(.03,fraction),1)
   if rec.elapsed<BUILD_SECONDS:continue
   if not _clear(id):
    rec.body.queue_free();structures.erase(id);states[id]="empty";rejected.emit(id);continue
   for collision:CollisionShape3D in rec.solid:collision.set_deferred("disabled",false)
   states[id]="settling";rec.settle=1
  elif states[id]=="settling":
   rec.settle=int(rec.settle)-1
   if int(rec.settle)<=0:
    # Collision shapes were committed at the end of the previous tick.
    if is_instance_valid(rec.projection):rec.projection.queue_free();rec.projection=null
    states[id]="ready";_remove_barriers(id);built.emit(id)
