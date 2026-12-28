extends Node3D
## Original Arc VII receiver gauntlet prototype. All room boundaries, including
## the three sealed doors, are physical. The projection is never a body.
const Pair=preload("res://gameplay/counterpart_pair.gd")
const ROOM_HALF_WIDTH:=8.0
const LOBBY_START:=Vector3(0,.015,34)
const ARRAY_POSITION:=Vector3(-7.2,0,27.0)
const ARRAY_FULL:="res://assets/environment/orison/orison_array.glb"
const ARRAY_LOW:="res://assets/environment/orison/orison_array_mobile.glb"
const ROOMS=[
 {"z":11.0,"start":Vector3(0,.015,14.0),"a":Vector3(-2.4,.015,10.0),"b":Vector3(2.4,.015,10.0),"via":[]},
 {"z":0.0,"start":Vector3(0,.015,3.8),"a":Vector3(-3.4,.015,-3.2),"b":Vector3(3.4,.015,-3.2),"via":[Vector3(-3.4,.015,3.8)]},
 {"z":-11.0,"start":Vector3(0,.015,-7.0),"a":Vector3(-3.1,.015,-13.1),"b":Vector3(3.1,.015,-13.1),"via":[Vector3(-3.1,.015,-7.0)]}
]
signal completed(index:int)
signal crossed(index:int)
var doors:Array[StaticBody3D]=[]
var door_shapes:Array[CollisionShape3D]=[]
var door_visuals:Array[Node3D]=[]
var lamps:Array[MeshInstance3D]=[]
var indicators:Array[Array]=[]
var indicator_levels:Array[int]=[0,0,0]
var receiver_lamps:Array[Array]=[]
var receiver_states:Array[Vector2i]=[Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO]
var pairs:Array[RefCounted]=[]
var materials:Dictionary={}
var current:=0
var completed_count:=0
var crossed_count:=0
var opened:Array[bool]=[false,false,false]
var static_batches:Array[MultiMeshInstance3D]=[]
var batched_originals:Array[MeshInstance3D]=[]
var batched_count:=0
var enable_static_batching:=true
var listening_array:Node3D
var listening_array_low:=false
var listening_array_body:StaticBody3D
## Set by World before entering the scene tree. Standalone fixtures retain Balanced.
var initial_render_profile:="balanced"
# Primitive meshes are immutable after creation. Cache only identical authored
# dimensions/segments; materials, transforms, bodies and dynamic state remain separate.
var _primitive_meshes:Dictionary={}
func _box_mesh(size:Vector3)->BoxMesh:
 var key:=Vector4(size.x,size.y,size.z,0)
 if not _primitive_meshes.has(key):
  var mesh:=BoxMesh.new();mesh.size=size;_primitive_meshes[key]=mesh
 return _primitive_meshes[key]
func _cylinder_mesh(radius:float,height:float)->CylinderMesh:
 var key:=Vector4(radius,height,0,1)
 if not _primitive_meshes.has(key):
  var mesh:=CylinderMesh.new();mesh.top_radius=radius;mesh.bottom_radius=radius;mesh.height=height;mesh.radial_segments=24;_primitive_meshes[key]=mesh
 return _primitive_meshes[key]
func _ring_mesh(outer:float,inner:float)->TorusMesh:
 var key:=Vector4(outer,inner,0,2)
 if not _primitive_meshes.has(key):
  var mesh:=TorusMesh.new();mesh.outer_radius=outer;mesh.inner_radius=inner;mesh.rings=24;mesh.ring_segments=8;_primitive_meshes[key]=mesh
 return _primitive_meshes[key]

func make_mat(key:String,tint:Color,metal:=0.0,emission:=0.0)->void:
 var m:=StandardMaterial3D.new();m.albedo_color=tint;m.metallic=metal;m.roughness=.65
 if emission>0:m.emission_enabled=true;m.emission=tint;m.emission_energy_multiplier=emission
 materials[key]=m
func surface(key:String,name_:String,scale_m:float)->void:
 var m:=ShaderMaterial.new();m.shader=preload("res://assets/environment/orison/world_surface.gdshader");m.set_shader_parameter("surface_map",load("res://assets/environment/orison/"+name_+".png"));m.set_shader_parameter("scale_m",scale_m);materials[key]=m
func _ready()->void:
 make_mat("floor",Color("#23253a"),.35)
 make_mat("wall",Color("#34344c"),.3)
 make_mat("ivory",Color("#a2a3b5"),.35)
 make_mat("brass",Color("#a27c48"),.68)
 make_mat("signal",Color("#5ee0dd"),.2,.9)
 make_mat("closed",Color("#da795c"),.2,.7)
 make_mat("dark",Color("#111927"),.15)
 surface("floor0","survey",3.4);surface("floor1","baffle",3.0);surface("floor2","reply",3.7);surface("wall","wall",3.1);surface("ivory","shell",2.2)
 _build()
 _batch_fixed_boxes()
func box(at:Vector3,size:Vector3,key:String,parent:Node3D=self)->MeshInstance3D:
 var m:=MeshInstance3D.new();m.mesh=_box_mesh(size);m.material_override=materials[key];parent.add_child(m);m.position=at;return m
func solid(at:Vector3,size:Vector3,key:String)->StaticBody3D:
 var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;add_child(body);body.position=at
 var sh:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=size;sh.shape=s;body.add_child(sh);box(Vector3.ZERO,size,key,body);return body
func cylinder(at:Vector3,radius:float,height:float,key:String)->void:
 var m:=MeshInstance3D.new();m.mesh=_cylinder_mesh(radius,height);m.material_override=materials[key];add_child(m);m.position=at
func ring(at:Vector3,outer:float,inner:float,key:String,rot:Vector3=Vector3.ZERO)->void:
 var m:=MeshInstance3D.new();m.mesh=_ring_mesh(outer,inner);m.material_override=materials[key];add_child(m);m.position=at;m.rotation=rot
func beam(a:Vector3,b:Vector3,width:float,key:String)->void:
 var d:=b-a;var m:=box((a+b)*.5,Vector3(width,width,d.length()),key)
 m.look_at(b,Vector3.UP if absf(d.normalized().dot(Vector3.UP))<.98 else Vector3.RIGHT)
func receiver_art(p:Vector3,source:bool)->void:
 # Floor markings, offset overhead receiver lamps, no fake collision.
 for k in 3:
  var x:float=-.4+float(k)*.4
  box(p+Vector3(x,.009,.96),Vector3(.10,.015,.35),"signal" if source else "ivory")
 ring(p+Vector3.UP*3.65,.56,.43,"brass",Vector3(PI/2,0,0))
 ring(p+Vector3.UP*3.65,.39,.32,"signal" if source else "ivory",Vector3(PI/2,0,0))
 beam(p+Vector3.UP*4.1,p+Vector3.UP*4.65,.09,"brass")
func pad(p:Vector3,source:bool)->MeshInstance3D:
 cylinder(p+Vector3.UP*.014,.81,.02,"brass")
 cylinder(p+Vector3.UP*.031,.68,.018,"signal" if source else "ivory")
 cylinder(p+Vector3.UP*.047,.51,.013,"dark")
 for i in 4:
  var a:=float(i)*TAU/4;var offset:=Vector3(cos(a),0,sin(a))*.56
  box(p+offset+Vector3.UP*.057,Vector3(.12,.016,.12),"signal" if source else "ivory")
 var status:=box(p+Vector3.UP*.062,Vector3(.52,.015,.07),"dark")
 return status
func _build()->void:
 var slab:=solid(Vector3(0,-.25,0),Vector3(16,.5,38),"floor")
 slab.get_child(1).hide()
 box(Vector3(0,-.25,12.25),Vector3(16,.5,13.5),"floor0")
 box(Vector3(0,-.25,0),Vector3(16,.5,11),"floor1")
 box(Vector3(0,-.25,-12.25),Vector3(16,.5,13.5),"floor2")
 solid(Vector3(-8,2.5,0),Vector3(.48,5,38),"wall")
 solid(Vector3(8,2.5,0),Vector3(.48,5,38),"wall")
 # Walkable vestibule is part of this sector, not another teleport.
 for side in [-1,1]:
  solid(Vector3(4.95*side,2.5,19),Vector3(6.1,5,.48),"wall")
  solid(Vector3(11*side,2.5,19),Vector3(6,5,.48),"wall")
 _build_lobby()
 solid(Vector3(0,2.5,-19),Vector3(16,5,.48),"wall")
 for i in ROOMS.size():
  var r:Dictionary=ROOMS[i];var z:float=r.z;var gate_z:=z-5.5
  # Doors span the central opening and cannot be circumvented inside the room.
  for side in [-1,1]:
   solid(Vector3(4.8*side,2.5,gate_z),Vector3(6.4,5,.52),"wall")
   box(Vector3(1.9*side,2.0,gate_z+.32),Vector3(.38,4,.35),"brass")
   for h in [0.45,2.0,3.55]:
    box(Vector3(1.9*side,h,gate_z+.53),Vector3(.26,.27,.10),"dark")
    box(Vector3(1.9*side,h,gate_z+.59),Vector3(.12,.13,.025),"signal")
   box(Vector3(7.53*side,.65,z),Vector3(.19,.13,10.0),"signal")
  solid(Vector3(0,4.7,gate_z),Vector3(3.3,1,.55),"ivory")
  var door:=StaticBody3D.new();door.collision_layer=1;door.collision_mask=0;add_child(door);door.position=Vector3(0,2.05,gate_z);doors.append(door)
  var col:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(3.4,4.1,.46);col.shape=sh;door.add_child(col);door_shapes.append(col)
  var art:=Node3D.new();door.add_child(art);door_visuals.append(art)
  box(Vector3.ZERO,Vector3(3.4,4.1,.46),"ivory",art)
  for y in [-1.74,1.74]:
   box(Vector3(0,y,.30),Vector3(3.12,.26,.13),"brass",art)
  for slat in 7:
   box(Vector3(-1.32+float(slat)*.44,0,.26),Vector3(.11,3.7,.10),"dark",art)
  var lamp:=box(Vector3(0,3.96,gate_z+.37),Vector3(1.3,.13,.13),"closed");lamps.append(lamp)
  receiver_lamps.append([pad(r.a,true),pad(r.b,false)])
  var segments:Array=[]
  for k in 6:segments.append(box(Vector3(-.95+k*.38,3.65,gate_z+.37),Vector3(.27,.10,.11),"dark"))
  indicators.append(segments)
  receiver_art(r.a,true);receiver_art(r.b,false);pairs.append(Pair.new())
  # Floor stripe and original different overhead antenna motifs, without
  # altering the capsule path. Obstacles in room II and III are real.
  for j in 5:
   box(Vector3(0,.008,z+3.6-j*1.6),Vector3(.12,.012,.6),"brass")
  if i==0:
   # Survey chamber: suspended concentric listening instrument.
   for rr in [1.35,1.0,.66]:
    ring(Vector3(0,3.55,z+1.3),rr,rr-.10,"brass",Vector3(0,0,PI/2))
   box(Vector3(0,3.55,z+1.3),Vector3(.20,.20,1.1),"signal")
   for side in [-1,1]:
    box(Vector3(0,3.55,z+1.3+side*.62),Vector3(.37,.37,.15),"brass")
    ring(Vector3(0,3.55,z+1.3+side*.72),.32,.23,"ivory",Vector3(PI/2,0,0))
   for wing in [-1,1]:
    beam(Vector3(0,4.65,z+1.3),Vector3(wing*2.0,3.55,z+1.3),.12,"ivory")
  if i==1:
   # Obscuration chamber: asymmetrical tall acoustic baffles, physically
   # represented by the central solid pedestal.
   solid(Vector3(0,1.35,-.4),Vector3(2.2,2.7,3.3),"dark")
   for vane in 7:
    var at:=Vector3(-.85+vane*.28,2.88,-.4)
    box(at,Vector3(.10,.42,3.05),"ivory")
    box(at+Vector3.UP*.24,Vector3(.08,.05,2.7),"signal" if vane%2==0 else "brass")
   for side in [-1,1]:
    box(Vector3(side*1.12,1.8,-.4),Vector3(.08,1.25,2.7),"brass")
    for slat in 5:box(Vector3(side*1.17,.9+slat*.32,-.4),Vector3(.06,.055,2.3),"signal")
  if i==2:
   solid(Vector3(0,1.5,-10.0),Vector3(2.4,3,4.2),"ivory")
   solid(Vector3(-5.6,1.35,-11.8),Vector3(.8,2.7,3.1),"wall")
   # Reply chamber: crystalline signal keel, not another cube.
   for side in [-1,1]:
    beam(Vector3(side*1.05,3.0,-8.0),Vector3(0,4.5,-10.0),.16,"brass")
    beam(Vector3(side*1.05,3.0,-12.0),Vector3(0,4.5,-10.0),.16,"brass")
   ring(Vector3(0,3.55,-10.0),.79,.65,"signal",Vector3(PI/2,0,0))
   box(Vector3(0,3.5,-10.0),Vector3(.35,.7,.35),"brass")
  for k in 7:
   var x:float=-6.0+k*2.0
   box(Vector3(x,4.75,z),Vector3(.12,.18,5.0),"brass" if i==2 else "ivory")
func _build_lobby()->void:
 var slab:=solid(Vector3(0,-.25,29),Vector3(28,.5,20),"floor");slab.get_child(1).hide()
 box(Vector3(0,-.25,29),Vector3(28,.5,20),"floor2")
 for side in [-1,1]:
  solid(Vector3(side*14,2.5,29),Vector3(.48,5,20),"wall")
  box(Vector3(side*13.7,.6,29),Vector3(.12,.09,18),"signal")
  # Architectural ribs, asymmetric wall recesses, authentic low collision
  # along the side rather than obstacles populating the main walkway.
  for j in 5:
   var z:=20.8+j*3.9
   solid(Vector3(side*12.7,.8,z),Vector3(1.65,1.6,1.0),"wall")
   beam(Vector3(side*12.7,4.3,z),Vector3(side*6.2,5.4,z),.16,"brass")
   beam(Vector3(side*6.2,5.4,z),Vector3(0,5.7,z),.12,"ivory")
   box(Vector3(side*12.0,1.3,z),Vector3(.08,.22,.52),"signal")
 solid(Vector3(0,2.5,39.0),Vector3(28,5,.48),"wall")
 # Raised visitor panels flanking the central path; physical shapes align.
 for i in 3:
  var z:=23.0+i*5.2
  solid(Vector3(8.0,.65,z),Vector3(2.2,1.3,2.0),"wall")
  box(Vector3(8.0,1.34,z),Vector3(2.16,.07,1.96),"brass")
  box(Vector3(8.0,1.39,z-.3),Vector3(1.30,.025,.30),"signal")
 for j in 9:box(Vector3(0,.009,21+j*2),Vector3(.12,.016,.8),"brass")
 # Original observatory window: one texture and real wall behind, so it
 # does not imply a passage. Structural frame clarifies the viewing glass.
 var stars:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(11.3,2.65);stars.mesh=quad
 var sky_mat:=StandardMaterial3D.new();sky_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;sky_mat.albedo_texture=load("res://assets/environment/orison/starfield.png");sky_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 stars.material_override=sky_mat;add_child(stars);stars.position=Vector3(-13.70,3.25,28);stars.rotation.y=PI/2
 for z in [22.28,28.0,33.72]:box(Vector3(-13.62,3.25,z),Vector3(.18,2.82,.16),"brass")
 for y in [1.88,4.62]:box(Vector3(-13.62,y,28),Vector3(.18,.15,11.55),"brass")
 for side in [-1,1]:
  for j in 5:
   var z:=21.1+j*4.0
   box(Vector3(side*8.6,5.67,z),Vector3(10.1,.11,3.55),"wall")
 # Central aperture skylight panels deliberately leave a dark signal spine;
 # the side roof surfaces have real texture and lightweight support ribs.
 # Original high/low sculptural aperture on the western side. Physical
 # foundation and dish envelope are invariant under a render-profile swap.
 listening_array_body=StaticBody3D.new();listening_array_body.collision_layer=1;listening_array_body.collision_mask=0;add_child(listening_array_body);listening_array_body.position=ARRAY_POSITION
 var base:=CollisionShape3D.new();var cylinder_shape:=CylinderShape3D.new();cylinder_shape.radius=1.85;cylinder_shape.height=.76;base.shape=cylinder_shape;base.position.y=.38;listening_array_body.add_child(base)
 var dish:=CollisionShape3D.new();var shell_shape:=BoxShape3D.new();shell_shape.size=Vector3(4.35,4.30,1.15);dish.shape=shell_shape;dish.position=Vector3(0,3.22,-.25);listening_array_body.add_child(dish)
 set_render_profile(initial_render_profile)
func set_render_profile(profile:String)->void:
 if not is_instance_valid(listening_array_body):return
 var low:=profile=="performance"
 if is_instance_valid(listening_array) and listening_array_low==low:return
 var path:=ARRAY_LOW if low else ARRAY_FULL
 var packed:=load(path) as PackedScene if ResourceLoader.exists(path) else null
 if packed==null:return
 if is_instance_valid(listening_array):remove_child(listening_array);listening_array.queue_free()
 listening_array=packed.instantiate() as Node3D;add_child(listening_array);listening_array.position=ARRAY_POSITION;listening_array_low=low
 for mesh in listening_array.find_children("*","MeshInstance3D",true,false):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func active_region()->Rect2:
 if current>=ROOMS.size():return Rect2()
 var z:float=ROOMS[current].z
 return Rect2(-7.6,z-5.24,15.2,10.8)
func _open(index:int)->void:
 if opened[index]:return
 opened[index]=true;completed_count+=1
 # Keep the collision sealed until visual lift completes. No door closes
 # on a player. The deferred shape write respects the physics lock.
 var tw:=create_tween();tw.tween_property(door_visuals[index],"position:y",4.5,.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
 tw.tween_callback(func():door_shapes[index].set_deferred("disabled",true);lamps[index].material_override=materials.signal;completed.emit(index))
 current+=1
func tick(dt:float,enabled:bool,actor:CharacterBody3D,power:RefCounted)->void:
 if not enabled or not is_instance_valid(actor):return
 # Completion is not gate opening alone: witness the actual capsule crossing.
 if crossed_count<ROOMS.size() and opened[crossed_count] and door_shapes[crossed_count].disabled:
  var prior:Dictionary=ROOMS[crossed_count]
  var pos:=actor.global_position
  if actor.is_on_floor() and absf(pos.x)<1.45 and pos.z<float(prior.z)-6.15:
   var id:=crossed_count;crossed_count+=1;crossed.emit(id)
 if current>=ROOMS.size():return
 var index:=current
 var r:Dictionary=ROOMS[index]
 var pair:RefCounted=pairs[index]
 var released:bool=pair.tick(dt,true,actor,power,r.a,r.b)
 var p:Vector3=actor.global_position
 var b:Vector3=r.b
 var physically_present:bool=actor.is_on_floor() and absf(p.y-b.y)<.25 and Vector2(p.x-b.x,p.z-b.z).length()<.65
 var state:=Vector2i(1 if power.projection_at(r.a,.65) else 0,1 if physically_present else 0)
 if state!=receiver_states[index]:
  receiver_states[index]=state
  receiver_lamps[index][0].material_override=materials.signal if state.x else materials.dark
  receiver_lamps[index][1].material_override=materials.signal if state.y else materials.dark
 var level:=6 if released else clampi(floori(float(pair.held)/.85*6),0,6)
 if level!=indicator_levels[index]:
  indicator_levels[index]=level
  for j in 6:indicators[index][j].material_override=materials.signal if j<level else materials.dark
 if released:_open(index)

## Room-partitioned static box batching. Moving doors and state indicators
## remain independent; collision shapes and original transforms stay untouched.
func _batch_fixed_boxes()->void:
 if not enable_static_batching:return
 var groups:= {}
 for item in find_children("*","MeshInstance3D",true,false):
  var m:=item as MeshInstance3D
  if not m.visible or not m.mesh is BoxMesh or lamps.has(m):continue
  if indicators.any(func(a):return a.has(m)) or receiver_lamps.any(func(a):return a.has(m)):continue
  var parent:=m.get_parent()
  var animated:=false
  while parent!=self and parent!=null:
   if door_visuals.has(parent) or doors.has(parent):animated=true;break
   parent=parent.get_parent()
  if animated:continue
  var local:=global_transform.affine_inverse()*m.global_transform
  var z:=local.origin.z
  var region_index:=3 if z>19.0 else (0 if z>5.5 else (1 if z>-5.5 else 2))
  var key:="%s:%d"%[m.material_override.get_instance_id(),region_index]
  if not groups.has(key):groups[key]={"material":m.material_override,"items":[]}
  groups[key].items.append({"node":m,"transform":local.scaled_local(m.mesh.size)})
 var unit:=BoxMesh.new();unit.size=Vector3.ONE
 for key in groups:
  var spec:Dictionary=groups[key];var entries:Array=spec.items
  if entries.size()<3:continue
  var batch:=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_3D;batch.mesh=unit;batch.instance_count=entries.size()
  for i in entries.size():
   batch.set_instance_transform(i,entries[i].transform);entries[i].node.hide();batched_originals.append(entries[i].node);batched_count+=1
  var node:=MultiMeshInstance3D.new();node.multimesh=batch;node.material_override=spec.material;add_child(node);static_batches.append(node)
func set_static_batching_visible(value:bool)->void:
 for node in static_batches:node.visible=value
 for item in batched_originals:item.visible=not value


## Expedition-only restore from a previously completed chapter. No progression,
## charge expenditure, reward or emitted completion signal.
func restore_completed()->void:
 current=ROOMS.size();crossed_count=ROOMS.size();completed_count=ROOMS.size()
 for i in ROOMS.size():
  opened[i]=true;door_shapes[i].set_deferred("disabled",true);door_visuals[i].position.y=4.5
  lamps[i].material_override=materials.signal
  indicator_levels[i]=6
  for segment in indicators[i]:segment.material_override=materials.signal
