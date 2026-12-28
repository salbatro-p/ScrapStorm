extends Node3D
## One stateful gameplay system for both the exploration route and arena ward.
## All beam geometry is clipped by actual world ray tests. A source cannot
## energize a disconnected route. Cosmetic motion never writes player poses.
signal turned(id:String,orientation:int)
signal route_changed(solved:bool,powered:int)
signal ward_changed(exposed:bool)
const Optic=preload("res://world/meridian_optic.gd")
const Layout=preload("res://world/meridian_prism_layout.gd")
const ARABIC_FONT=preload("res://assets/ui/fonts/world_arabic.tres")
const TURN_SECONDS:=.42
const WARD_SECONDS:=6.8
const POLL_SECONDS:=.22
var orientations:Dictionary={}
var stations:Dictionary={}
var rotors:Dictionary={}
var labels:Dictionary={}
var endpoints:Dictionary={}
var beams:Array[Dictionary]=[]
var turns:Dictionary={}
var powered_ids:Array[String]=[]
var route_segments:Array[Dictionary]=[]
var solved:=false
var sealed:=false
var battle_mode:=false
var ward_open:=false
var ward_remaining:=0.0
var language:="en"
var _poll:=0.0
var _color_dim:StandardMaterial3D
var _color_live:StandardMaterial3D
var _color_outer:StandardMaterial3D
var _flow_material:ShaderMaterial
var signal_clock:=0.0
var reduced_motion:=false
var _color_core:StandardMaterial3D
var _color_case:StandardMaterial3D
var _color_ward:StandardMaterial3D
var _optic:StandardMaterial3D
var _optic_ward:StandardMaterial3D
var _optic_outline:ArrayMesh
var _beam_mesh:CylinderMesh
var _station_core_mesh:ArrayMesh
var _endpoint_core_mesh:ArrayMesh
var _socket_mesh:PrismMesh
var _pointer_mesh:BoxMesh
var _ring_cache:Dictionary={}
var render_profile:="balanced"
func _mat(tone:Color,glow:float=0.0,transparent:=false)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=tone
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED if glow>0 else BaseMaterial3D.SHADING_MODE_PER_VERTEX
 m.roughness=.6;m.metallic=.20
 if glow>0:m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.emission_enabled=true;m.emission=tone;m.emission_energy_multiplier=glow
 if transparent:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 return m
func _mesh(parent:Node3D,mesh:Mesh,mat:Material,at:Vector3)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat;n.position=at;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(n);return n
func _cached_ring(diameter:float)->TorusMesh:
 var low:=render_profile=="performance"
 var key:="%0.3f/%s"%[diameter,"low" if low else "full"]
 if not _ring_cache.has(key):
  var m:=TorusMesh.new();m.inner_radius=diameter*.43;m.outer_radius=diameter*.5;m.rings=18;m.ring_segments=5 if low else 6
  _ring_cache[key]=m
 return _ring_cache[key]
func _ring(parent:Node3D,mat:Material,diameter:float,at:Vector3)->MeshInstance3D:
 var instance:=_mesh(parent,_cached_ring(diameter),mat,at)
 instance.set_meta("prism_ring_diameter",diameter);return instance
func set_render_profile(profile:String)->void:
 if profile==render_profile:return
 var was_low:=render_profile=="performance"
 render_profile=profile
 if was_low==(render_profile=="performance"):return
 for node:MeshInstance3D in find_children("*","MeshInstance3D",true,false):
  if node.has_meta("prism_ring_diameter"):node.mesh=_cached_ring(float(node.get_meta("prism_ring_diameter")))
func setup(restored:=false,battle:=false,profile:="balanced")->void:
 render_profile=profile
 for child in get_children():remove_child(child);child.queue_free()
 orientations=Layout.INITIAL.duplicate()
 if restored:
  for id in Layout.ORDER:orientations[id]=Layout.SOLUTION[id]
 stations.clear();rotors.clear();labels.clear();endpoints.clear();beams.clear();turns.clear();powered_ids.clear();route_segments.clear()
 sealed=restored;battle_mode=battle;solved=false;ward_open=false;ward_remaining=0;_poll=0
 _color_dim=_mat(Color("#374c5a"))
 _color_live=_mat(Color("#73cfc8"),.16)
 _color_outer=_mat(Color(.38,.66,.83,.13),.08,true)
 signal_clock=0.0
 if _flow_material==null:
  var shader:=load("res://assets/effects/meridian_signal_halo.gdshader") as Shader
  if shader!=null:
   _flow_material=ShaderMaterial.new();_flow_material.shader=shader
 if _flow_material!=null:_flow_material.set_shader_parameter("signal_clock",signal_clock)
 _color_core=_mat(Color("#b8eae8"),.12)
 _color_case=_mat(Color("#9a8767"));_color_case.metallic=.62;_color_case.roughness=.48
 _color_ward=_mat(Color("#cf94e1"),.19)
 _optic=_mat(Color("#315461"));_optic.roughness=.24;_optic.metallic=.43
 _optic_ward=_mat(Color("#655178"));_optic_ward.roughness=.29;_optic_ward.metallic=.35
 # The four optical materials use vertex-colour facets; other meshes
 # without a colour array retain their existing uniform material colour.
 for m in [_optic,_optic_ward,_color_dim,_color_live]:m.vertex_color_use_as_albedo=true
 if _optic_outline==null:_optic_outline=_make_optic_outline()
 if _beam_mesh==null:
  _beam_mesh=CylinderMesh.new();_beam_mesh.top_radius=.5;_beam_mesh.bottom_radius=.5;_beam_mesh.height=1.0;_beam_mesh.radial_segments=6;_beam_mesh.rings=0
 if _station_core_mesh==null:_station_core_mesh=Optic.new().build(Vector3(.69,.82,.68))
 if _endpoint_core_mesh==null:_endpoint_core_mesh=Optic.new().build(Vector3(.44,.63,.40))
 if _pointer_mesh==null:
  _pointer_mesh=BoxMesh.new();_pointer_mesh.size=Vector3(.13,.16,.86)
 if _socket_mesh==null:
  _socket_mesh=PrismMesh.new();_socket_mesh.size=Vector3(.20,.19,.20)
 for id in Layout.ORDER:_station(id)
 if battle_mode:_station("ward")
 for id in Layout.POINTS:
  if Layout.PORTS.has(id):continue
  if id.begins_with("ward") and not battle_mode:continue
  _endpoint(id)
 for i in range(6):
  var outer:=_mesh(self,_beam_mesh,_flow_material if _flow_material!=null else _color_outer,Vector3.ZERO)
  var inner:=_mesh(self,_beam_mesh,_color_core,Vector3.ZERO)
  outer.hide();inner.hide();beams.append({"outer":outer,"inner":inner})
 set_language(language);set_physics_process(true)
func _make_optic_outline()->ArrayMesh:
 var verts:=PackedVector3Array()
 var norms:=PackedVector3Array()
 for z in [-.37,.37]:
  var points:=[Vector3(-.34,-.39,z),Vector3(.34,-.39,z),Vector3(0,.42,z)]
  for i in range(3):
   var a:Vector3=points[i];var b:Vector3=points[(i+1)%3]
   var d:Vector3=(b-a).normalized();var width:=Vector3(-d.y,d.x,0)*.023
   for p in [a-width,a+width,b+width,a-width,b+width,b-width]:
    verts.append(p);norms.append(Vector3.BACK if z>0 else Vector3.FORWARD)
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=norms
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh
func _station(id:String)->void:
 var n:=Node3D.new();n.name="Prism_"+id.to_upper();n.position=Layout.POINTS[id];n.set_meta("prism_id",id);add_child(n);stations[id]=n
 var hoop:=_ring(n,_color_case,1.45,Vector3.ZERO);hoop.rotation.x=PI*.5
 var rotor:=Node3D.new();rotor.name="Rotor";n.add_child(rotor);rotors[id]=rotor
 var jewel:=_mesh(rotor,_station_core_mesh,_optic if id!="ward" else _optic_ward,Vector3.ZERO)
 _mesh(rotor,_optic_outline,_color_live if id!="ward" else _color_ward,Vector3.ZERO)
 var band:=_ring(rotor,_color_case,.89,Vector3.ZERO);band.rotation.z=PI*.5
 _mesh(rotor,_pointer_mesh,_color_live if id!="ward" else _color_ward,Vector3(0,0,-.47))
 rotor.rotation.y=Layout.yaw(id,int(orientations[id]))
 # Discrete authored output sockets make each local choice visible.
 for i in range(3):
  var direction:=Layout.direction(id,i)
  var mark:=_mesh(n,_socket_mesh,_color_case,direction*.92+Vector3.DOWN*.12)
  mark.rotation.y=Layout.yaw(id,i)
 var label:=Label3D.new();label.font_size=34;label.pixel_size=.005;label.outline_size=7;label.position.y=1.02;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.visibility_range_end=24;label.visibility_range_end_margin=2;label.modulate=Color("#f0e8d9");n.add_child(label);labels[id]=label
func _endpoint(id:String)->void:
 var n:=Node3D.new();n.name="Endpoint_"+id;n.position=Layout.POINTS[id];add_child(n)
 var core:=_mesh(n,_endpoint_core_mesh,_color_dim,Vector3.ZERO);core.rotation.z=PI*.14
 var band:=_ring(n,_color_case,.75,Vector3.ZERO);band.rotation.x=PI*.5
 endpoints[id]=core
func station(id:String)->Node3D:
 return stations.get(id) as Node3D
func can_turn(id:String)->bool:
 return stations.has(id) and not turns.has(id) and not (sealed and id!="ward") and (id!="ward" or battle_mode)
func request_turn(id:String)->String:
 if not stations.has(id):return "missing"
 if not can_turn(id):return "busy" if turns.has(id) else "locked"
 _begin_turn(id,posmod(int(orientations[id])+1,3));return "started"
func _begin_turn(id:String,to:int)->void:
 var rotor:Node3D=rotors[id]
 turns[id]={"from":rotor.rotation.y,"to":Layout.yaw(id,to),"target":to,"elapsed":0.0};_poll=0.0
func seal_route()->bool:
 if sealed or not solved:return false
 sealed=true
 return true
func set_reduced_motion(value:bool)->void:
 reduced_motion=value

func _physics_process(dt:float)->void:
 # Shared cosmetic clock updates only while this system is really simulating.
 # No new geometry, no per-beam allocations and no changes to ray clipping.
 if not reduced_motion and _flow_material!=null and not route_segments.is_empty():
  signal_clock=fmod(signal_clock+dt,100.)
  _flow_material.set_shader_parameter("signal_clock",signal_clock)
 if not turns.is_empty():
  var done:Array[String]=[]
  for id in turns:
   var turn:Dictionary=turns[id];turn.elapsed=minf(float(turn.elapsed)+dt,TURN_SECONDS)
   var rotor:Node3D=rotors[id]
   rotor.rotation.y=lerp_angle(float(turn.from),float(turn.to),smoothstep(0.0,1.0,float(turn.elapsed)/TURN_SECONDS))
   if turn.elapsed>=TURN_SECONDS:done.append(id)
  for id in done:
   orientations[id]=turns[id].target;turns.erase(id)
   if id=="ward" and orientations[id]==1:ward_remaining=WARD_SECONDS
   if id=="ward" and orientations[id]!=1:ward_remaining=0
   _refresh_label(id);turned.emit(id,int(orientations[id]))
  if not done.is_empty():_poll=0.0
 if battle_mode and ward_remaining>0:
  ward_remaining=maxf(0.0,ward_remaining-dt)
  if ward_remaining<=0.0 and not turns.has("ward") and int(orientations.ward)==1:_begin_turn("ward",2)
 _poll-=dt
 if _poll<=0:_poll=POLL_SECONDS;refresh_route()
func _ray_segment(a:Vector3,b:Vector3)->Dictionary:
 var start:=to_global(a);var end:=to_global(b)
 var dir:=start.direction_to(end)
 var q:=PhysicsRayQueryParameters3D.create(start+dir*.025,end-dir*.025,1)
 q.collide_with_areas=false
 var hit:=get_world_3d().direct_space_state.intersect_ray(q)
 if hit.is_empty():return {"a":start,"b":end,"clear":true}
 return {"a":start,"b":hit.position,"clear":false}
func _trace(from:String,to:String,out:Array[Dictionary])->bool:
 var segment:=_ray_segment(Layout.POINTS[from],Layout.POINTS[to])
 segment["from"]=from;segment["to"]=to;out.append(segment)
 return bool(segment.clear)
func refresh_route()->void:
 if not is_inside_tree():return
 var next_segments:Array[Dictionary]=[];var next_powered:Array[String]=["source"]
 var current:="source";var target:="a";var complete:=false;var reached:=0
 # Max four physical edges, no cycles in the authored graph. Every edge must
 # really connect; do not award success when a beam has been clipped.
 for _i in range(4):
  if not _trace(current,target,next_segments):break
  next_powered.append(target)
  if target=="receiver":complete=true;break
  if not Layout.PORTS.has(target) or target=="ward" or turns.has(target):break
  current=target;target=Layout.port(current,int(orientations[current]))
  if current in Layout.ORDER and target==( "b" if current=="a" else ("c" if current=="b" else "receiver")):reached+=1
 var next_ward:=false
 if battle_mode:
  next_powered.append("ward_source")
  if _trace("ward_source","ward",next_segments):
   next_powered.append("ward")
   if not turns.has("ward"):
    var to:=Layout.port("ward",int(orientations.ward))
    if _trace("ward",to,next_segments):
     next_powered.append(to)
     next_ward=to=="ward_receiver" and ward_remaining>0.0
 var change:=next_segments!=route_segments
 var old_solved:=solved;var old_ward:=ward_open
 solved=complete;ward_open=next_ward
 route_segments=next_segments;powered_ids=next_powered
 if change:
  for i in range(beams.size()):
   var pair:Dictionary=beams[i]
   if i>=route_segments.size():pair.outer.hide();pair.inner.hide();continue
   var part:Dictionary=route_segments[i]
   var a:Vector3=part.a;var b:Vector3=part.b;var d:=a.distance_to(b)
   if d<.045:pair.outer.hide();pair.inner.hide();continue
   var basis:=Basis(Quaternion(Vector3.UP,a.direction_to(b)))
   var center:=(a+b)*.5
   pair.outer.global_transform=Transform3D(basis*Basis.from_scale(Vector3(.14,d,.14)),center)
   pair.inner.global_transform=Transform3D(basis*Basis.from_scale(Vector3(.038,d,.038)),center)
   pair.outer.show();pair.inner.show()
  for id in endpoints:
   endpoints[id].material_override=_color_live if id in powered_ids else _color_dim
 if old_solved!=solved or change:route_changed.emit(solved,reached)
 if old_ward!=ward_open:ward_changed.emit(ward_open)
func set_language(lang:String)->void:
 language="ar" if lang=="ar" else "en"
 for id in labels:_refresh_label(id)
func _refresh_label(id:String)->void:
 if not labels.has(id):return
 var label:Label3D=labels[id]
 label.font=ARABIC_FONT if language=="ar" else null
 label.text_direction=TextServer.DIRECTION_RTL if language=="ar" else TextServer.DIRECTION_LTR
 var port:=int(orientations[id])+1
 label.text=("حاجز المنشور · %d/3"%port if id=="ward" else "منشور %s · %d/3"%[id.to_upper(),port]) if language=="ar" else ("WARD PRISM · %d/3"%port if id=="ward" else "PRISM %s · %d/3"%[id.to_upper(),port])
