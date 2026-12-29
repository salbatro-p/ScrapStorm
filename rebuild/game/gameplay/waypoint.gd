extends Node3D
var label:Label3D
var ring:MeshInstance3D
var orb:MeshInstance3D
var beam:MeshInstance3D
var title:="Relay"
var completed:=false
var target_color:=Color("#51d9ce")
const LABEL_PIXEL_SIZE:=0.006
const ARABIC_FONT=preload("res://assets/ui/fonts/world_arabic.tres")


var chassis:MeshInstance3D
var marker_kind:="station"
var status_material:StandardMaterial3D

## Survey tags are Asterion hardware, not floating crystals or shafts of light.
## Different physical glyph geometry is readable independent of color.
func _classify()->String:
 var en:=str(get_meta("caption_en",title)).to_upper()
 if "EXTRACTION" in en:return "exit"
 if "ECHO" in en or "ARCHIVE" in en:return "record"
 if "GUARDIAN" in en or "WITNESS" in en:return "threat"
 if "SUPPORT" in en or "LOCK" in en:return "demolition"
 return "station"

func _bar(st:SurfaceTool,at:Vector3,dimensions:Vector3,yaw:float=0.0)->void:
 var box:=BoxMesh.new();box.size=dimensions;st.append_from(box,0,Transform3D(Basis(Vector3.UP,yaw),at))

func _survey_glyph(kind:String)->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Four separated L brackets leave the center readable even on a tight door.
 for x in [-1.0,1.0]:
  for z in [-1.0,1.0]:
   _bar(st,Vector3(x*.54,0,z*.66),Vector3(.32,.035,.055))
   _bar(st,Vector3(x*.69,0,z*.51),Vector3(.055,.035,.32))
 # Physical category silhouettes: exit = two chevrons, archive = barcode,
 # threat = triangle, demolition = diagonal bars, station = interrupted rail.
 match kind:
  "exit":
   for z in [-.18,.18]:
    _bar(st,Vector3(-.14,0,z),Vector3(.07,.035,.40),-.79)
    _bar(st,Vector3(.14,0,z),Vector3(.07,.035,.40),.79)
  "record":
   for i in 5:_bar(st,Vector3(-.24+i*.12,0,0),Vector3(.045,.035,.45 if i%2==0 else .28))
  "threat":
   _bar(st,Vector3(0,0,.21),Vector3(.53,.035,.065))
   _bar(st,Vector3(-.14,0,-.04),Vector3(.065,.035,.55),-.52)
   _bar(st,Vector3(.14,0,-.04),Vector3(.065,.035,.55),.52)
  "demolition":
   _bar(st,Vector3.ZERO,Vector3(.065,.035,.66),.78)
   _bar(st,Vector3.ZERO,Vector3(.065,.035,.66),-.78)
  _:
   for z in [-.20,.20]:_bar(st,Vector3(0,0,z),Vector3(.55,.035,.07))
 return st.commit()

func _ready()->void:
 marker_kind=_classify()
 status_material=StandardMaterial3D.new();status_material.albedo_color=target_color;status_material.emission_enabled=true;status_material.emission=target_color;status_material.emission_energy_multiplier=.42;status_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var metal:=StandardMaterial3D.new();metal.albedo_color=Color("#27383e");metal.roughness=.62;metal.metallic=.48
 ring=MeshInstance3D.new();ring.name="SurveyGlyph";ring.mesh=_survey_glyph(marker_kind);ring.material_override=status_material;ring.position.y=.095;ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(ring)
 chassis=MeshInstance3D.new();chassis.name="TransponderHousing";var housing:=BoxMesh.new();housing.size=Vector3(.32,.38,.22);chassis.mesh=housing;chassis.material_override=metal;chassis.position.y=.28;add_child(chassis)
 orb=MeshInstance3D.new();orb.name="SignalLamella";var stripe:=BoxMesh.new();stripe.size=Vector3(.23,.055,.235);orb.mesh=stripe;orb.material_override=status_material;orb.position.y=.40;orb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(orb)
 beam=MeshInstance3D.new();beam.name="Antenna";var aerial:=BoxMesh.new();aerial.size=Vector3(.045,.28,.055);beam.mesh=aerial;beam.material_override=status_material;beam.position=Vector3(.09,.60,0);beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(beam)
 # A world-anchored label is preserved, with bounded apparent text size.
 label=Label3D.new();set_caption(title);label.font_size=32;label.outline_size=7;label.modulate=Color("#e8f6f4");label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.pixel_size=LABEL_PIXEL_SIZE;label.position.y=1.85;label.no_depth_test=false;add_child(label)

## World labels must use the same explicit bilingual font resources as HUD.
## Avoid the platform default fallback (WebGL reported invalid font data on
## dynamic Arabic damage labels). Select Arabic shaping for mixed captions.
func set_caption(value:String)->void:
 title=value
 if label==null:return
 var rtl:=false
 for i in value.length():
  var code:=value.unicode_at(i)
  if code>=0x0600 and code<=0x08FF:rtl=true;break
 # Keep the original successful Latin glyph metrics and only use the
 # explicit bilingual fallback where Arabic shaping is required.
 var desired:Font=ARABIC_FONT if rtl else null
 if label.font!=desired:label.font=desired
 var direction:=TextServer.DIRECTION_RTL if rtl else TextServer.DIRECTION_AUTO
 if label.text_direction!=direction:label.text_direction=direction
 if label.text!=value:label.text=value

func _process(dt:float)->void:
 if completed:return
 # Preserve world anchored wayfinding while capping close-up screen size.
 if label:
  var cam:=get_viewport().get_camera_3d()
  if is_instance_valid(cam):
   var dist:=cam.global_position.distance_to(label.global_position)
   # Label3D.set_pixel_size regenerates its text mesh; scale its transform
   # instead, preserving the same apparent size while avoiding glyph rebuilds.
   var desired_scale:=clampf(dist*0.00112,0.0005,LABEL_PIXEL_SIZE)/LABEL_PIXEL_SIZE
   if not is_equal_approx(label.scale.x,desired_scale):label.scale=Vector3.ONE*desired_scale
 # A transponder remains physically anchored. Only the status LED changes;
 # there is no floating, rotating gem to imply a magical power.
 if is_instance_valid(beam):beam.visible=not completed and not bool(get_meta("relay_locked",false))

func mark_done()->void:
 completed=true
 if ring: ring.visible=false
 if orb: orb.visible=false
 if beam: beam.visible=false
 if chassis:chassis.visible=false
 if label:label.visible=false

func set_relay_visual(mode:String,locked:bool,index:int=0)->void:
 set_meta("relay_mode",mode);set_meta("relay_locked",locked);set_meta("relay_index",index)
 if mode=="frozen" and locked and not has_node("IceShell"):
  var shell:=MeshInstance3D.new();shell.name="IceShell"
  var mesh:=CylinderMesh.new();mesh.top_radius=0.52;mesh.bottom_radius=0.68;mesh.height=1.9;mesh.radial_segments=6
  shell.mesh=mesh;var m:=StandardMaterial3D.new();m.albedo_color=Color(0.26,0.67,0.92,0.45);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.roughness=0.22;m.metallic=0.1;m.emission_enabled=true;m.emission=Color("#195989");m.emission_energy_multiplier=0.7
  shell.material_override=m;add_child(shell);shell.position.y=1.0
 elif not locked and has_node("IceShell"):
  get_node("IceShell").queue_free()
 if mode=="resonance" and not orb.has_meta("afterlight_core"):
  orb.set_meta("afterlight_core",true)
  # The original interaction ray targets 1.26m above the marker. Match
  # actual receiver geometry to that target instead of asking the player to
  # aim at invisible air. The mast and head are purely visual.
  var module:=BoxMesh.new();module.size=Vector3(.46,.25,.34);orb.mesh=module;orb.position.y=1.26
  var ceramic:=StandardMaterial3D.new();ceramic.albedo_color=Color("#665883");ceramic.metallic=.32;ceramic.roughness=.36
  orb.material_override=ceramic
  var mast:=MeshInstance3D.new();mast.name="ReceiverMast";var stem:=BoxMesh.new();stem.size=Vector3(.15,.79,.18)
  mast.mesh=stem;mast.material_override=chassis.material_override;mast.position.y=.47
  chassis.add_child(mast)
  for i in 3:
   var socket:=MeshInstance3D.new();var slat:=BoxMesh.new();slat.size=Vector3(.055,.03,.20);socket.mesh=slat;socket.material_override=status_material;socket.position=Vector3((i-1)*.115,.145,0);orb.add_child(socket)
  if beam:beam.hide()
 if mode=="resonance" and locked and not has_node("ResonanceCage"):
  var cage:=Node3D.new();cage.name="ResonanceCage";add_child(cage)
  var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  material.albedo_color=[Color("#9bdfff"),Color("#e6bb77"),Color("#be9eff")][clampi(index,0,2)]
  for i in range(3):
   var latch:=BoxMesh.new();latch.size=Vector3(.055,.54,.07)
   var band:=MeshInstance3D.new();band.mesh=latch;band.material_override=material;band.position=Vector3((i-1)*.17,1.26,.17)
   cage.add_child(band)
 elif not locked and has_node("ResonanceCage"):
  var cage:=get_node("ResonanceCage");remove_child(cage);cage.queue_free()
 if ring and ring.material_override is StandardMaterial3D:
  var material:StandardMaterial3D=ring.material_override
  var color:=(Color("#9685c6") if locked else Color("#c5abff")) if mode=="resonance" else (Color("#719fbb") if locked else Color("#60e8bf"))
  material.albedo_color=color;material.emission=color
