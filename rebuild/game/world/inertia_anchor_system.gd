extends Node3D
## Physical local machine clamp. The bridge bodies move through physics;
## the player's transform is never written. The only power locks an aligned
## mechanism for a bounded interval, with an occupied-deck safety hold.
signal anchor_accepted(id:String,seconds:float)
signal anchor_rejected(id:String,reason:String)
signal anchor_released(id:String)
signal crossing_verified(id:String)
signal ward_changed(open:bool)

const ARABIC_FONT=preload("res://assets/ui/fonts/world_arabic.tres")
const LATIN_FONT=preload("res://assets/ui/fonts/world_latin.tres")
const WIDTH:=4.8
const AMPLITUDE:=9.5
const RATE:=.46
const ALIGN_TOLERANCE:=.63
const DEFAULT_HOLD:=8.0
const LAYOUT:=[
 {"id":"intake","near_z":16.0,"far_z":4.0,"phase":-1.12,"station":Vector3(-4.25,0,18.2)},
 {"id":"return","near_z":-15.0,"far_z":-30.0,"phase":.72,"station":Vector3(4.25,0,-12.8)}
]
var bridges:Dictionary={}
var stations:Dictionary={}
var station_mechanism:Dictionary={}
var held_id:=""
var hold_left:=0.0
var hold_seconds:=DEFAULT_HOLD
var language:="en"
var observer:Node3D
var _label_tick:=0.0
var _body_material:StandardMaterial3D
var _rail_material:StandardMaterial3D
var _deco_material:StandardMaterial3D
var _lamp_materials:Dictionary={}
var _deck_status_materials:Dictionary={}
var _deck_status_meshes:Dictionary={}
var _deck_status_batches:Dictionary={}
var _labels:Dictionary={}
var ward_enabled:=false
var ward_phase:=1.4
var ward_visual:Node3D

func _mat(color:String,glow:=0.0)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=Color(color);m.roughness=.78;m.metallic=.13
 if glow>0:m.emission_enabled=true;m.emission=m.albedo_color;m.emission_energy_multiplier=glow
 return m

func _box(parent:Node3D,at:Vector3,size:Vector3,material:Material,solid:=false)->MeshInstance3D:
 var mesh:=BoxMesh.new();mesh.size=size
 var visual:=MeshInstance3D.new();visual.mesh=mesh;visual.material_override=material
 parent.add_child(visual);visual.position=at
 if solid:
  var shape:=BoxShape3D.new();shape.size=size
  var collision:=CollisionShape3D.new();collision.shape=shape;parent.add_child(collision);collision.position=at
 return visual

func setup(add_ward:=false)->void:
 _body_material=_mat("#3b413d")
 _rail_material=_mat("#85765f")
 _deco_material=_mat("#bf9a62",.20)
 for row:Dictionary in LAYOUT:
  var id:String=row.id
  var near:float=row.near_z;var far:float=row.far_z
  var length:float=near-far+.28
  var body:=AnimatableBody3D.new();body.name="InertialDeck_"+id;body.collision_layer=1;body.collision_mask=0;body.sync_to_physics=true
  # Author the initial transform BEFORE entering the physics world.
  # Web export's sync_to_physics can otherwise restore the just-registered
  # zero transform, losing the Y/Z support position when the first X update
  # occurs. Native body/server readback is required in both render targets.
  body.position=Vector3(sin(float(row.phase))*AMPLITUDE,-.18,(near+far)*.5);add_child(body)
  _box(body,Vector3.ZERO,Vector3(WIDTH,.36,length),_body_material,true)
  # Already-authored six trim pieces become a physical state witness.
  # Each bridge has its own opaque status material; no added mesh or light.
  var status_material:=_mat("#bf9a62",.20)
  _deck_status_materials[id]=status_material
  var trim:Array[MeshInstance3D]=[]
  for side in [-1,1]:
   _box(body,Vector3(side*(WIDTH*.5-.12),.72,0),Vector3(.22,1.08,length-.16),_rail_material,true)
   trim.append(_box(body,Vector3(side*(WIDTH*.5-.12),1.28,0),Vector3(.27,.12,length-.16),status_material))
  for i in range(1,5):
   trim.append(_box(body,Vector3(0,.19,-length*.5+i*length/5.0),Vector3(WIDTH-.62,.025,.08),status_material))
  # Render-only local instancing; the same six authored boxes, transforms,
  # shared status material and physics body. Quality keeps original meshes.
  # No trim piece ever had a collider, and the physical rails are unchanged.
  var instanced:=MultiMesh.new();instanced.transform_format=MultiMesh.TRANSFORM_3D
  var unit:=BoxMesh.new();unit.size=Vector3.ONE;instanced.mesh=unit
  instanced.instance_count=trim.size()
  for i in trim.size():
   var size:Vector3=(trim[i].mesh as BoxMesh).size
   instanced.set_instance_transform(i,Transform3D(Basis.from_scale(size),trim[i].position))
  var batch:=MultiMeshInstance3D.new();batch.name="StatusTrimBatch";batch.multimesh=instanced
  batch.material_override=status_material;batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;batch.visible=false
  body.add_child(batch);_deck_status_batches[id]=batch;_deck_status_meshes[id]=trim
  bridges[id]={"body":body,"phase":float(row.phase),"near":near,"far":far,"entered":false,"crossed":false,"x":body.position.x,"occupied":false}
  _add_station(id,row.station,id)
  # A real controller on the opposite bank allows safe return in Expedition.
  var opposite:=Vector3(-float(row.station.x),0,far-2.2)
  _add_station(id+"_north",opposite,id)
 if add_ward:_setup_ward()
 _update_labels()
 
func _add_station(id:String,at:Vector3,mechanism:String)->void:
 var station:=StaticBody3D.new();station.name="AnchorStation_"+id;station.collision_layer=1;station.collision_mask=0;add_child(station);station.position=at
 _box(station,Vector3(0,.56,0),Vector3(.84,1.12,.66),_body_material,true)
 _box(station,Vector3(0,1.24,0),Vector3(1.1,.25,.82),_rail_material,true)
 var lamp:=_mat("#d1a25f",.42);_lamp_materials[id]=lamp
 _box(station,Vector3(0,1.43,.12),Vector3(.66,.12,.55),lamp)
 var label:=Label3D.new();label.name="AnchorStatus";label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.pixel_size=.005;label.font_size=27;label.outline_size=6;label.visibility_range_end=16;label.position.y=1.95
 station.add_child(label);_labels[id]=label
 stations[id]=station;station_mechanism[id]=mechanism

func mechanism_for(id:String)->String:return str(station_mechanism.get(id,id))

func _setup_ward()->void:
 ward_enabled=true
 var station:=StaticBody3D.new();station.name="AnchorStation_ward";station.collision_layer=1;station.collision_mask=0;add_child(station);station.position=Vector3(8.3,0,-39.0)
 _box(station,Vector3(0,.7,0),Vector3(1.2,1.4,.90),_body_material,true)
 _box(station,Vector3(0,1.51,0),Vector3(1.65,.30,1.16),_rail_material,true)
 ward_visual=Node3D.new();ward_visual.name="InertiaWardActuator";station.add_child(ward_visual);ward_visual.position=Vector3(0,2.04,.06)
 _box(ward_visual,Vector3.ZERO,Vector3(1.38,.25,.26),_rail_material)
 _box(ward_visual,Vector3(.58,0,.03),Vector3(.27,.56,.32),_deco_material)
 _box(ward_visual,Vector3(-.58,0,.03),Vector3(.27,.56,.32),_deco_material)
 ward_visual.rotation.z=sin(ward_phase)*1.08
 var lamp:=_mat("#d1a25f",.42);_lamp_materials["ward"]=lamp
 _box(station,Vector3(0,1.76,.36),Vector3(.78,.12,.32),lamp)
 var label:=Label3D.new();label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.pixel_size=.005;label.font_size=27;label.outline_size=6;label.visibility_range_end=16;label.position.y=2.95
 station.add_child(label);_labels["ward"]=label;stations["ward"]=station;station_mechanism["ward"]="ward"

func set_observer(actor:Node3D)->void:observer=actor
func set_language(value:String)->void:
 language="ar" if value=="ar" else "en";_update_labels()
func target_position(id:String)->Vector3:
 if not stations.has(id):return Vector3.INF
 return stations[id].global_position+Vector3.UP*(1.76 if id=="ward" else 1.35)
func aligned(id:String)->bool:
 id=mechanism_for(id)
 if id=="ward":return ward_enabled and absf(sin(ward_phase))<=.23
 return bridges.has(id) and absf(float(bridges[id].x))<=ALIGN_TOLERANCE
func crossed(id:String)->bool:
 return bridges.has(id) and bool(bridges[id].crossed)
func _occupied(id:String)->bool:
 if not is_instance_valid(observer) or not bridges.has(id):return false
 var b:Dictionary=bridges[id];var p:=to_local(observer.global_position)
 return absf(p.x-float(b.x))<=WIDTH*.5+.35 and p.z<=float(b.near)+.24 and p.z>=float(b.far)-.24 and p.y>=-.25 and p.y<=1.65

func _reject(id:String,reason:String)->bool:
 anchor_rejected.emit(id,reason);return false
func can_anchor(id:String)->String:
 id=mechanism_for(id)
 if not bridges.has(id) and not (ward_enabled and id=="ward"):return "unknown"
 if held_id==id:return "already"
 if not held_id.is_empty() and _occupied(held_id):return "occupied"
 if not aligned(id):return "align"
 return ""

func try_anchor(id:String)->bool:
 var reason:=can_anchor(id)
 if not reason.is_empty():return _reject(id,reason)
 id=mechanism_for(id)
 if not held_id.is_empty():_release()
 held_id=id;hold_left=hold_seconds
 anchor_accepted.emit(id,hold_left)
 if id=="ward":ward_changed.emit(true)
 _update_labels();return true

func _release()->void:
 if held_id.is_empty():return
 var prior:=held_id
 if bridges.has(prior) and not bool(bridges[prior].crossed):bridges[prior].entered=false
 held_id="";hold_left=0.0;anchor_released.emit(prior)
 if prior=="ward":ward_changed.emit(false)
 _update_labels()

func _physics_process(dt:float)->void:
 if not held_id.is_empty():hold_left=maxf(0,hold_left-dt)
 for id:String in bridges:
  var b:Dictionary=bridges[id]
  if id!=held_id:
   b.phase=wrapf(float(b.phase)+RATE*dt,-PI,PI)
   b.x=sin(float(b.phase))*AMPLITUDE
   # Only the authored moving mechanism transform is updated. Player motion
   # stays under native CharacterBody3D physics.
   var body:AnimatableBody3D=b.body;body.position.x=float(b.x)
  var on_deck:=_occupied(id)
  if id==held_id and on_deck and is_instance_valid(observer):
   var p:=to_local(observer.global_position)
   if p.z<float(b.near)-.35 and p.z>float(b.far)+.3 and observer.has_method("is_on_floor") and observer.call("is_on_floor"):b.entered=true
  if id==held_id and bool(b.entered) and not bool(b.crossed) and is_instance_valid(observer):
   var p:=to_local(observer.global_position)
   if p.z<float(b.far)-.30 and absf(p.x-float(b.x))<WIDTH*.5 and observer.has_method("is_on_floor") and observer.call("is_on_floor"):
    b.crossed=true;crossing_verified.emit(id)
  b.occupied=on_deck
  bridges[id]=b
 if ward_enabled and held_id!="ward" and is_instance_valid(ward_visual):
  ward_phase=wrapf(ward_phase+dt*1.1,-PI,PI)
  ward_visual.rotation.z=sin(ward_phase)*1.08
 if not held_id.is_empty() and hold_left<=0 and not _occupied(held_id):_release()
 _label_tick-=dt
 if _label_tick<=0:_label_tick=.10;_update_labels()

func _update_labels()->void:
 # Continuous clear color (never a flashing effect, including reduced
 # motion). Only the actual held deck changes its visible rail/seam state.
 for id:String in _deck_status_materials:
  var material:StandardMaterial3D=_deck_status_materials[id]
  var locked:=held_id==id
  var tone:=Color("#72dabf") if locked else Color("#bf9a62")
  if material.albedo_color!=tone:
   material.albedo_color=tone;material.emission=tone
   material.emission_energy_multiplier=.55 if locked else .20
 for id:String in _labels:
  var mechanism:=mechanism_for(id)
  var label:Label3D=_labels[id]
  var lamp:StandardMaterial3D=_lamp_materials[id]
  var text:=""
  var color:Color
  if held_id==mechanism:
   color=Color("#8ddfc8")
   text=("ثابت %.1f ث" if language=="ar" else "ANCHORED %.1fs")%hold_left if hold_left>0 else ("اعبر بأمان" if language=="ar" else "CLEAR DECK SAFELY")
  elif aligned(mechanism):
   color=Color("#f1c774");text="ثبّت الآن" if language=="ar" else "ANCHOR NOW"
  else:
   color=Color("#bb7f65");text="انتظر المحاذاة" if language=="ar" else "WAIT FOR ALIGNMENT"
  if label.text!=text:
   label.font=ARABIC_FONT if language=="ar" else LATIN_FONT
   label.text_direction=TextServer.DIRECTION_RTL if language=="ar" else TextServer.DIRECTION_AUTO
   label.text=text
  lamp.albedo_color=color;lamp.emission=color

func set_profile(profile:String)->void:
 var low:=profile=="performance"
 var materials:Array=[_body_material,_rail_material,_deco_material]
 materials.append_array(_lamp_materials.values())
 materials.append_array(_deck_status_materials.values())
 for m:StandardMaterial3D in materials:
  if m==null:continue
  m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
  m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if low else BaseMaterial3D.SPECULAR_SCHLICK_GGX
 for n in find_children("*","MeshInstance3D",true,false):
  n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 for id:String in _deck_status_batches:
  _deck_status_batches[id].visible=low
  for trim:MeshInstance3D in _deck_status_meshes[id]:trim.visible=not low
