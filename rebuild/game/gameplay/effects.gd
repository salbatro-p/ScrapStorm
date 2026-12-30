extends Node3D
## Original, budgeted visual feedback. No external assets.
var debris:Array[RigidBody3D]=[]
var scraps:Array[Node3D]=[]
var last_collected_core_scrap:int=0
var _scrap_mesh:PrismMesh
var _scrap_band:TorusMesh
var _core_mesh:ArrayMesh
var _core_cage:ArrayMesh
var _core_material:StandardMaterial3D
var _ring_geometry:TorusMesh
var _pop_geometry:SphereMesh
var _debris_geometry:BoxMesh
var fx_count:int=0
var rng:=RandomNumberGenerator.new()
var mats:Dictionary={}
const MAX_AUDIO_VOICES:=8
const AUDIO_PRIORITY:={"plasma":4,"module_shift":2,"enemy_step":-1,"enemy_warning":3,"core_collect":2,"meteor":4,"servo_jam":3,"cascade_charge":4,"cascade_link":3,"warning":4,"shield":3,"arc":3,"pulse":3,"magnet":3,"slow":3,"guard":3,"thread":3,"forge":3,"shatter":3,"impact":2,"relay":2,"collect":1,"radio":1}
const AUDIO_GAIN:={"plasma":-8.0,"module_shift":-13.0,"enemy_warning":-10.0,"core_collect":-9.0,"meteor":-8.0,"servo_jam":-10.0,"cascade_charge":-8.0,"cascade_link":-13.0,"warning":-8.0,"arc":-7.0,"pulse":-8.0,"shield":-9.0,"thread":-10.0,"forge":-9.0,"collect":-12.0,"radio":-13.0}
var audio_voices:Array[Dictionary]=[]
var audio_streams:Dictionary={}
var audio_sequence:=0
var audio_rng:=RandomNumberGenerator.new()
const SignalVFX=preload("res://gameplay/signal_vfx.gd")
var signal_vfx:Node3D
var graphics_profile:="balanced"
const TETHER=preload("res://assets/effects/magnetic_tether.gdshader")
var magnetic_tether:MeshInstance3D

func _ready()->void:
 rng.seed=0x5A4C
 audio_rng.seed=0x3A771
 signal_vfx=SignalVFX.new();signal_vfx.profile=graphics_profile;add_child(signal_vfx)
 magnetic_tether=MeshInstance3D.new()
 magnetic_tether.name="MagneticTether"
 var tube:=CylinderMesh.new();tube.top_radius=.058;tube.bottom_radius=.075;tube.height=1.0;tube.radial_segments=8;tube.rings=1;tube.cap_top=false;tube.cap_bottom=false
 magnetic_tether.mesh=tube
 var tether_material:=ShaderMaterial.new();tether_material.shader=TETHER
 magnetic_tether.material_override=tether_material
 magnetic_tether.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 magnetic_tether.hide();add_child(magnetic_tether)

func mat(color:Color,glow:bool=false)->StandardMaterial3D:
 var key:=str(color)+str(glow)
 if mats.has(key):return mats[key]
 var m:=StandardMaterial3D.new();m.albedo_color=color;m.metallic=0.55 if not glow else 0.1;m.roughness=0.64
 if glow:
  m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=1.8
 mats[key]=m;return m

func piece(mesh:Mesh,position_:Vector3,color:Color,glow:bool,node:Node3D=null)->MeshInstance3D:
 var x:=MeshInstance3D.new();x.mesh=mesh;x.material_override=mat(color,glow);(self if node==null else node).add_child(x);x.global_position=position_
 return x

func beam(a:Vector3,b:Vector3,radius:float,color:Color,duration:float=0.24)->void:
 if a.distance_squared_to(b)<0.01 or fx_count>28:return
 var root:=Node3D.new();add_child(root);root.global_position=a;root.look_at(b,Vector3.FORWARD if absf(a.direction_to(b).dot(Vector3.UP))>0.95 else Vector3.UP)
 var length:float=a.distance_to(b)
 var mesh:=CylinderMesh.new();mesh.top_radius=radius;mesh.bottom_radius=radius*0.6;mesh.height=length;mesh.radial_segments=10
 var x:=MeshInstance3D.new();x.mesh=mesh;x.material_override=mat(color,true);root.add_child(x);x.rotation.x=PI/2;x.position.z=-length*0.5
 var halo:=MeshInstance3D.new();halo.mesh=mesh;var m:=StandardMaterial3D.new();m.albedo_color=Color(color,0.23);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 halo.material_override=m;root.add_child(halo);halo.rotation.x=PI/2;halo.position.z=-length*0.5;halo.scale=Vector3(2.7,1,2.7)
 fx_count+=1
 var t:=root.create_tween();t.tween_property(x,"scale",Vector3(0.08,1,0.08),duration).set_trans(Tween.TRANS_CUBIC);t.parallel().tween_property(halo,"scale",Vector3(0.1,1,0.1),duration);t.tween_callback(func():fx_count=maxi(0,fx_count-1);root.queue_free())

var _plasma_tube:CylinderMesh
var _plasma_annulus:TorusMesh
var _plasma_halo_material:StandardMaterial3D
var _plasma_envelope_material:ShaderMaterial
var _plasma_front_material:StandardMaterial3D
const PLASMA_COMPRESSION=preload("res://assets/effects/plasma_compression.gdshader")
## Focused plasma visually differs from the electrical discharge: a dense
## pale filament, warm magenta envelope and traveling compression fronts.
## Follow the casting palm rather than leaving a disconnected world-space ray.
func tracked_arc(origin:Callable,b:Vector3,color:Color)->void:
 if is_instance_valid(signal_vfx):signal_vfx.follow_arc(origin,b,color)

func tracked_plasma(origin:Callable,b:Vector3,color:Color,strong:bool)->void:
 if not origin.is_valid() or fx_count>28:return
 var a:Vector3=origin.call()
 if a.distance_to(b)<.1:return
 if _plasma_tube==null:
  _plasma_tube=CylinderMesh.new();_plasma_tube.top_radius=1.0;_plasma_tube.bottom_radius=.86;_plasma_tube.height=1.0;_plasma_tube.radial_segments=12;_plasma_tube.rings=6;_plasma_tube.cap_top=false;_plasma_tube.cap_bottom=false
 if _plasma_annulus==null:
  _plasma_annulus=TorusMesh.new();_plasma_annulus.inner_radius=.92;_plasma_annulus.outer_radius=1.0;_plasma_annulus.rings=16;_plasma_annulus.ring_segments=5
 if _plasma_halo_material==null:
  _plasma_halo_material=StandardMaterial3D.new();_plasma_halo_material.albedo_color=Color(color,.15);_plasma_halo_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;_plasma_halo_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;_plasma_halo_material.no_depth_test=false
 if _plasma_envelope_material==null:
  _plasma_envelope_material=ShaderMaterial.new();_plasma_envelope_material.shader=PLASMA_COMPRESSION;_plasma_envelope_material.set_shader_parameter("tint",color)
 if _plasma_front_material==null:
  _plasma_front_material=StandardMaterial3D.new();_plasma_front_material.albedo_color=Color("#ffd0e6",.88);_plasma_front_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;_plasma_front_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var root:=Node3D.new();root.name="TrackedPlasmaCast";add_child(root)
 var outer:=piece(_plasma_tube,a,color,true,root);outer.material_override=_plasma_envelope_material;outer.rotation.x=PI*.5;outer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var core:=piece(_plasma_tube,a,Color("#fff5eb"),true,root);core.rotation.x=PI*.5;core.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var halo:=MeshInstance3D.new();halo.mesh=_plasma_tube;halo.material_override=_plasma_halo_material;halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(halo);halo.rotation.x=PI*.5
 # A short, physically separate throat around the palm makes the focused
 # discharge read at the real behind-the-shoulder camera, not only in profile.
 var throat:=MeshInstance3D.new();throat.mesh=_plasma_tube;throat.material_override=_plasma_envelope_material
 throat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;root.add_child(throat);throat.rotation.x=PI*.5
 var fronts:Array[MeshInstance3D]=[]
 var count:=2 if graphics_profile=="performance" else 3
 for i in count:
  var r:=piece(_plasma_annulus,a,Color("#ffb4d3"),true,root);r.material_override=_plasma_front_material;r.rotation.x=PI*.5;r.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;fronts.append(r)
 var glow:OmniLight3D
 if strong:
  glow=OmniLight3D.new();glow.light_color=color;glow.light_energy=1.8;glow.omni_range=2.3;glow.shadow_enabled=false;root.add_child(glow)
 fx_count+=1
 var radius:=.28 if strong else .105
 var update:=func(t:float):
  if not origin.is_valid() or not is_instance_valid(root):return
  var from:Vector3=origin.call();var d:=from.distance_to(b)
  if d<.1:return
  root.global_position=from;root.look_at(b,Vector3.FORWARD if absf(from.direction_to(b).dot(Vector3.UP))>.95 else Vector3.UP)
  var envelope:=lerpf(1.0,.10,smoothstep(.35,1.0,t))
  core.position=Vector3(0,0,-d*.5);outer.position=core.position;halo.position=core.position
  core.scale=Vector3(radius*.39*envelope,d,radius*.39*envelope)
  outer.scale=Vector3(radius*envelope,d,radius*envelope)
  halo.scale=Vector3(radius*1.75*envelope,d,radius*1.75*envelope)
  var throat_length:=minf(.42,d*.25)
  throat.position=Vector3(0,0,-throat_length*.5)
  var throat_radius:=radius*(1.14+.18*sin(t*TAU*2.0))*envelope
  throat.scale=Vector3(throat_radius,throat_length,throat_radius)
  for i in fronts.size():
   var along:=fposmod(t*1.45+float(i)/fronts.size(),1.)
   fronts[i].position=Vector3(0,0,-d*along)
   var r:=radius*(1.12+.52*sin(PI*along))*envelope
   fronts[i].scale=Vector3(r,.07*envelope,r)
  if is_instance_valid(glow):glow.light_energy=2.6*envelope
 update.call(0.0)
 var t:=root.create_tween();t.tween_method(update,0.0,1.0,.46 if strong else .34)
 t.tween_callback(func():fx_count=maxi(0,fx_count-1);root.queue_free())

var _plasma_spall_mesh:ArrayMesh
var _plasma_spall_material:StandardMaterial3D
func _ensure_plasma_spall()->void:
 if _plasma_spall_mesh!=null:return
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(12):
  var a:=TAU*float(i)/12.
  var dir:=Vector3(cos(a)*.72,sin(a)*.72,.38+.20*sin(a*3.)).normalized()
  var side:=dir.cross(Vector3.UP).normalized() if absf(dir.dot(Vector3.UP))<.93 else dir.cross(Vector3.RIGHT).normalized()
  var up:=dir.cross(side).normalized()
  var length:=.54+.19*cos(a*3.)
  var v0:=dir*.08
  var mid:=dir*(length*.43)
  var v1:=mid+side*.028
  var v2:=mid+up*.028
  var v3:=mid-side*.028
  var v4:=mid-up*.028
  var tip:=dir*length
  # Real tetrahedral/tapered hot fragments sharing one surface, not a
  # recolored spherical pop. No physics objects or gameplay reach.
  for triangle in [[v0,v1,v2],[v0,v2,v3],[v0,v3,v4],[v0,v4,v1],[tip,v2,v1],[tip,v3,v2],[tip,v4,v3],[tip,v1,v4]]:
   for j in 3:
    var p:Vector3=triangle[j]
    st.set_color(Color(1.0,.95,.82,1.) if p==v0 else (Color(1.0,.35,.56,.15) if p==tip else Color(1.0,.72,.66,.85)))
    st.add_vertex(p)
 _plasma_spall_mesh=st.commit()
 _plasma_spall_material=StandardMaterial3D.new();_plasma_spall_material.vertex_color_use_as_albedo=true
 _plasma_spall_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;_plasma_spall_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 _plasma_spall_material.cull_mode=BaseMaterial3D.CULL_DISABLED
func plasma_spall(at:Vector3,backward:Vector3)->void:
 if fx_count>35:return
 _ensure_plasma_spall()
 var n:=MeshInstance3D.new();n.name="PlasmaHotSpall";n.mesh=_plasma_spall_mesh;n.material_override=_plasma_spall_material;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(n);n.global_position=at
 var axis:=backward.normalized() if backward.length_squared()>.001 else Vector3.UP
 n.look_at(at-axis,Vector3.RIGHT if absf(axis.dot(Vector3.UP))>.95 else Vector3.UP)
 n.scale=Vector3.ONE*.16;fx_count+=1
 var t:=n.create_tween()
 t.tween_property(n,"scale",Vector3.ONE*1.2,.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 t.tween_property(n,"scale",Vector3.ONE*.07,.13).set_trans(Tween.TRANS_QUAD)
 t.tween_callback(func():fx_count=maxi(0,fx_count-1);n.queue_free())
func plasma_contact(at:Vector3,color:Color,backward:Vector3=Vector3.UP)->void:
 # Hot core, asymmetric expanding fragments and a slower shock rim.
 # Purely visual; count and authoritative collision stay unchanged.
 pop(at,Color("#fff0dd"),.48);plasma_spall(at,backward);ring(at,1.4,color,.44)

func arc(a:Vector3,b:Vector3,color:Color)->void:
 if is_instance_valid(signal_vfx):signal_vfx.arc(a,b,color)

func signal_wave(at:Vector3,radius:float,color:Color,form:String,duration:float)->void:
 if is_instance_valid(signal_vfx):signal_vfx.wave(at,radius,color,form,duration)

func set_graphics_profile(profile:String)->void:
 graphics_profile=profile
 if is_instance_valid(signal_vfx):signal_vfx.profile=profile

func update_magnetic_tether(from:Vector3,to:Vector3,enabled:bool)->void:
 if not is_instance_valid(magnetic_tether):return
 var delta:=to-from
 if not enabled or not delta.is_finite() or delta.length_squared()<0.04:
  magnetic_tether.hide();return
 var distance:=delta.length()
 var y:=delta/distance
 var x:=y.cross(Vector3.UP).normalized() if absf(y.dot(Vector3.UP))<.94 else y.cross(Vector3.RIGHT).normalized()
 var z:=x.cross(y).normalized()
 magnetic_tether.global_transform=Transform3D(Basis(x,y*distance,z),from+delta*.5)
 magnetic_tether.show()

func ring(at:Vector3,radius:float,color:Color,duration:float=0.55)->void:
 if fx_count>30:return
 if _ring_geometry==null:
  _ring_geometry=TorusMesh.new();_ring_geometry.inner_radius=.89;_ring_geometry.outer_radius=1.0;_ring_geometry.rings=32;_ring_geometry.ring_segments=6
 var node:=piece(_ring_geometry,at+Vector3.UP*0.12,color,true);node.scale=Vector3(0.3,0.3,0.3)
 fx_count+=1
 var t:=node.create_tween();t.tween_property(node,"scale",Vector3(radius,0.22,radius),duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO);t.tween_callback(func():fx_count=maxi(0,fx_count-1);node.queue_free())

func pop(at:Vector3,color:Color,size:float=0.60)->void:
 if fx_count>35:return
 if _pop_geometry==null:
  _pop_geometry=SphereMesh.new();_pop_geometry.radius=.5;_pop_geometry.height=1.0;_pop_geometry.radial_segments=10;_pop_geometry.rings=5
 var n:=piece(_pop_geometry,at,color,true);n.scale=Vector3.ONE*size
 fx_count+=1
 var t:=n.create_tween();t.tween_property(n,"scale",Vector3.ONE*0.04,0.24);t.tween_callback(func():fx_count=maxi(0,fx_count-1);n.queue_free())

func shatter(at:Vector3,size:float,color:Color,count:int=9)->void:
 var active:Array[RigidBody3D]=[]
 for b in debris:
  if is_instance_valid(b) and not b.is_queued_for_deletion():active.append(b)
 debris=active
 var limit:=mini(count,42-debris.size())
 for i in range(maxi(0,limit)):
  var r:=RigidBody3D.new();r.mass=0.7;r.collision_layer=8;r.collision_mask=1;r.linear_damp=0.4;r.angular_damp=0.8;r.continuous_cd=true
  var v:=Vector3(rng.randf_range(0.22,0.45),rng.randf_range(0.18,0.39),rng.randf_range(0.20,0.42))*clampf(size,0.5,1.8)
  var c:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=v;c.shape=s;r.add_child(c)
  if _debris_geometry==null:_debris_geometry=BoxMesh.new();_debris_geometry.size=Vector3.ONE
  var model:=MeshInstance3D.new();model.mesh=_debris_geometry;model.scale=v;model.material_override=mat(color.darkened(rng.randf_range(0,0.24)));r.add_child(model)
  add_child(r);r.global_position=at+Vector3(rng.randf_range(-0.4,0.4),rng.randf_range(0.3,1.4),rng.randf_range(-0.4,0.4))
  r.set_meta("magnet_size",float(v.length()));r.linear_velocity=Vector3(rng.randf_range(-3.0,3.0),rng.randf_range(2.1,4.4),rng.randf_range(-3.0,3.0));r.angular_velocity=Vector3(rng.randf_range(-5,5),rng.randf_range(-5,5),rng.randf_range(-5,5))
  debris.append(r)
  schedule_cleanup(r,12.0)

## Reusable visual resources: two draws for either pickup class. The
## guardian reward uses a distinct double-diamond outline and a faceted core,
## not just rarity color. Neither shape participates in gameplay collisions.
func _reward_triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
 for v in [a,b,c]:
  st.set_color(color);st.add_vertex(v)

func _reward_quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
 _reward_triangle(st,a,b,c,color);_reward_triangle(st,a,c,d,color)

func _core_bar(st:SurfaceTool,a:Vector3,b:Vector3,width:float,color:Color)->void:
 var axis:=a.direction_to(b)
 var x:=axis.cross(Vector3.RIGHT if absf(axis.dot(Vector3.UP))>.9 else Vector3.UP).normalized()*width
 var z:=axis.cross(x).normalized()*width
 var p:=[a-x-z,a+x-z,a+x+z,a-x+z,b-x-z,b+x-z,b+x+z,b-x+z]
 for face in [[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7],[0,3,2,1],[4,5,6,7]]:
  _reward_quad(st,p[face[0]],p[face[1]],p[face[2]],p[face[3]],color)

func _ensure_reward_meshes(guardian:bool)->void:
 if not guardian:
  if _scrap_mesh==null:
   _scrap_mesh=PrismMesh.new();_scrap_mesh.size=Vector3(.35,.41,.35)
   _scrap_band=TorusMesh.new();_scrap_band.inner_radius=.32;_scrap_band.outer_radius=.36;_scrap_band.rings=16;_scrap_band.ring_segments=6
  return
 if _core_mesh!=null:return
 _core_material=StandardMaterial3D.new()
 _core_material.vertex_color_use_as_albedo=true
 _core_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 _core_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var facets:=[Color("#fce6ac"),Color("#b87a3c"),Color("#e8ba72"),Color("#79533c")]
 # Eight-sided stepped metal/energy core. Flat per-face reflectance cues
 # are authored into vertex color; it needs no mobile shader or new light.
 var radii:=[.025,.16,.23,.16,.025];var heights:=[-.29,-.19,0.0,.19,.29]
 for j in range(4):
  for i in range(8):
   var a:=TAU*float(i)/8.0;var b:=TAU*float(i+1)/8.0
   var p:=Vector3(cos(a)*radii[j],heights[j],sin(a)*radii[j])
   var q:=Vector3(cos(b)*radii[j],heights[j],sin(b)*radii[j])
   var r:=Vector3(cos(b)*radii[j+1],heights[j+1],sin(b)*radii[j+1])
   var t:=Vector3(cos(a)*radii[j+1],heights[j+1],sin(a)*radii[j+1])
   _reward_quad(st,p,q,r,t,facets[(i+j*2)%4])
 _core_mesh=st.commit()
 st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for angle in [0.0,PI*.5]:
  var side:=Vector3(cos(angle),0,sin(angle))*.43
  var pts:=[Vector3.UP*.42,side,-Vector3.UP*.42,-side]
  for i in range(4):
   _core_bar(st,pts[i],pts[(i+1)%4],.023,Color("#91e5d6") if i%2==0 else Color("#e8ce91"))
 _core_cage=st.commit()

func loot(at:Vector3,amount:int,guardian:bool=false)->void:
 if amount<=0:return
 _ensure_reward_meshes(guardian)
 var n:=Node3D.new();add_child(n);n.global_position=at+Vector3.UP*0.65;n.set_meta("value",amount);n.set_meta("base_y",n.position.y);n.set_meta("seed",rng.randf_range(0,PI*2));n.set_meta("guardian_core",guardian)
 if guardian:
  n.name="GuardianCoreDrop"
  var core:=piece(_core_mesh,n.global_position,Color.WHITE,false,n);core.name="Core";core.material_override=_core_material
  var cage:=piece(_core_cage,n.global_position,Color.WHITE,false,n);cage.name="Cage";cage.material_override=_core_material
 else:
  piece(_scrap_mesh,n.global_position,Color("#e1ae55"),true,n)
  piece(_scrap_band,n.global_position,Color("#69d4d5"),true,n)
 scraps.append(n)

func move_loot(player:Node3D,dt:float,magnetic:bool,range_:float=18.0,pickup_radius:float=1.4)->int:
 var collected:=0
 last_collected_core_scrap=0
 for i in range(scraps.size()-1,-1,-1):
  var n:=scraps[i]
  if not is_instance_valid(n) or n.is_queued_for_deletion():scraps.remove_at(i);continue
  var target:=player.global_position+Vector3.UP*0.8
  var distance:=n.global_position.distance_to(target)
  if distance<clampf(pickup_radius,1.4,2.3):
   var value:=int(n.get_meta("value",1));collected+=value
   if bool(n.get_meta("guardian_core",false)):last_collected_core_scrap+=value
   n.queue_free();scraps.remove_at(i)
  elif magnetic and distance<range_:
   n.global_position=n.global_position.move_toward(target,dt*(18+distance*0.35))
  else:
   n.rotate_y(dt*1.8)
   n.position.y=float(n.get_meta("base_y"))+sin(Time.get_ticks_msec()/300.0+float(n.get_meta("seed")))*0.08
 return collected

## Bounded spatial one-shot mixer. Voices are allocated lazily and reused.
## Simultaneous impacts no longer restart the same playing source; critical
## feedback can replace older low-priority ambience/step/collection sounds.
func sound(key:String,at:Vector3,gain_offset:float=0.0,owner_id:int=0)->bool:
 var family:="enemy_warning" if key.begins_with("attack_warn_") else "enemy_step" if key.begins_with("enemy_step_") else ("step" if key.begins_with("step_") else key)
 var priority:int=int(AUDIO_PRIORITY.get(family,0))
 var clip:=key
 if key=="impact":
  var v:=audio_rng.randi_range(0,2)
  if v>0:clip+="_"+str(v)
 var source:AudioStream=audio_streams.get(clip)
 if source==null:
  var path:="res://assets/audio/"+clip+".wav"
  if not ResourceLoader.exists(path):return false
  source=load(path)
  if source==null:return false
  audio_streams[clip]=source
 var selected:Dictionary={}
 var same:Array[Dictionary]=[]
 for voice in audio_voices:
  if not voice.node.playing and selected.is_empty():selected=voice
  elif voice.node.playing and voice.family==family:same.append(voice)
 var max_same:=1 if family=="step" else (3 if family=="impact" else 2)
 if same.size()>=max_same:
  # Do not pile many identical spatial one-shots on top of each other.
  # Replace the oldest member of this family only, never a different alert.
  selected=same[0]
  for voice in same:
   if int(voice.sequence)<int(selected.sequence):selected=voice
 elif selected.is_empty() and audio_voices.size()<MAX_AUDIO_VOICES:
  var node:=AudioStreamPlayer3D.new()
  node.name="SfxVoice_%02d"%audio_voices.size();node.unit_size=4.0;node.max_distance=42.0;node.max_db=-5.0
  add_child(node)
  selected={"node":node,"family":"","priority":0,"sequence":0}
  audio_voices.append(selected)
 elif selected.is_empty():
  var score:=INF
  for voice in audio_voices:
   if int(voice.priority)>priority:continue
   var rank:=float(voice.priority)*1000000.0+float(voice.sequence)
   if rank<score:score=rank;selected=voice
 if selected.is_empty():return false
 var p:AudioStreamPlayer3D=selected.node
 if p.playing:p.stop()
 audio_sequence+=1
 selected.family=family;selected.priority=priority;selected.sequence=audio_sequence;selected.owner_id=owner_id
 p.stream=source
 # A reused pooled voice must be routed on every play, not just allocation.
 p.bus=&"Cues" if family in ["warning","radio","relay","collect","foldframe_lock","enemy_warning","core_collect"] else &"Effects"
 p.global_position=at
 p.max_distance=15.0 if family=="enemy_step" else (14.0 if family=="step" else (28.0 if family=="enemy_warning" else 42.0))
 p.volume_db=(-15.0 if family=="enemy_step" else (-12.0 if family=="step" else float(AUDIO_GAIN.get(family,-9.0))))+clampf(gain_offset,-24.0,0.0)
 p.pitch_scale=1.0 if family in ["enemy_step","enemy_warning"] else (audio_rng.randf_range(.96,1.04) if family!="step" else audio_rng.randf_range(.91,1.06))
 p.play()
 return true

## A warning is a short onset identifier, not an attack clock. Source ownership
## prevents an interrupted foe from stopping another foe's recycled voice.
func enemy_warning(style:String,at:Vector3,source_id:int)->bool:
 if source_id<=0 or style not in ["melee","pulse","charge","shock"]:return false
 cancel_enemy_warning(source_id)
 return sound("attack_warn_"+style,at,0.0,source_id)

func cancel_enemy_warning(source_id:int)->void:
 if source_id<=0:return
 for voice in audio_voices:
  if voice.family=="enemy_warning" and int(voice.get("owner_id",0))==source_id:
   voice.node.stop()
   voice.owner_id=0

func _mesh_descendants(node:Node,out:Array[MeshInstance3D])->void:
 if node is MeshInstance3D and node.mesh!=null and not bool(node.get_meta("render_cache_only",false)):out.append(node)
 for c in node.get_children():_mesh_descendants(c,out)

func shatter_from(target:Node3D,at:Vector3)->void:
 # The original visible components are reused as bounded physical fragments.
 var meshes:Array[MeshInstance3D]=[]
 _mesh_descendants(target,meshes)
 meshes.sort_custom(func(a:MeshInstance3D,b:MeshInstance3D):return a.get_aabb().size.length_squared()*a.global_basis.get_scale().length_squared()>b.get_aabb().size.length_squared()*b.global_basis.get_scale().length_squared())
 var active:Array[RigidBody3D]=[]
 for old in debris:
  if is_instance_valid(old) and not old.is_queued_for_deletion():active.append(old)
 debris=active
 var count:int=0
 for source:MeshInstance3D in meshes:
  if count>=14 or debris.size()>=42:break
  var bounds:=source.get_aabb();var ext:=source.global_basis.get_scale()*bounds.size
  if ext.length()<0.16:continue
  var body:=RigidBody3D.new();body.mass=clampf(ext.x*ext.y*ext.z*2,0.35,3.5);body.collision_layer=8;body.collision_mask=1;body.linear_damp=0.35;body.angular_damp=0.75;body.continuous_cd=true
  var shape:=BoxShape3D.new();shape.size=Vector3(maxf(0.07,ext.x),maxf(0.07,ext.y),maxf(0.07,ext.z))
  var collider:=CollisionShape3D.new();collider.shape=shape;body.add_child(collider)
  var visual:=MeshInstance3D.new();visual.mesh=source.mesh;visual.material_override=source.material_override;visual.scale=source.global_basis.get_scale();visual.position=-(bounds.get_center()*visual.scale);body.add_child(visual)
  for i in range(visual.mesh.get_surface_count()):
   var surf:Material=source.get_surface_override_material(i)
   if surf:visual.set_surface_override_material(i,surf)
  add_child(body);body.global_transform=Transform3D(source.global_basis.orthonormalized(),source.to_global(bounds.get_center()))
  var offset:Vector3=body.global_position-at
  var direction:=Vector3(offset.x,rng.randf_range(0.6,1.4),offset.z).normalized()
  body.set_meta("magnet_size",float(ext.length()));body.linear_velocity=direction*rng.randf_range(2,4.0);body.angular_velocity=Vector3(rng.randf_range(-3,3),rng.randf_range(-3,3),rng.randf_range(-3,3));debris.append(body);count+=1
  schedule_cleanup(body,12.0)
 if count<3:shatter(at,0.8,Color("#7d674e"),maxi(3,9-count))

func schedule_cleanup(node:Node,seconds:float)->void:
 if not is_instance_valid(node):return
 var timer:=Timer.new();timer.one_shot=true;timer.wait_time=seconds;add_child(timer)
 timer.timeout.connect(_cleanup_instance.bind(node.get_instance_id()),CONNECT_ONE_SHOT)
 timer.timeout.connect(timer.queue_free,CONNECT_ONE_SHOT);timer.start()

func _cleanup_instance(id:int)->void:
 var node:=instance_from_id(id)
 if is_instance_valid(node) and node is Node and not bool(node.get_meta("held",false)):node.queue_free()

func _exit_tree()->void:
 for voice in audio_voices:
  var p:AudioStreamPlayer3D=voice.node
  if is_instance_valid(p):p.stop();p.stream=null
 audio_voices.clear();audio_streams.clear()
