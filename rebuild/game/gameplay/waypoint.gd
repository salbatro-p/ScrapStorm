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


func _ready()->void:
 var m:=StandardMaterial3D.new();m.albedo_color=target_color;m.emission_enabled=true;m.emission=target_color;m.emission_energy_multiplier=1.3;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var torus:=TorusMesh.new();torus.inner_radius=0.48;torus.outer_radius=0.61;torus.rings=24;torus.ring_segments=6
 ring=MeshInstance3D.new();ring.mesh=torus;ring.material_override=m;ring.position.y=0.13;add_child(ring)
 var crystal:=PrismMesh.new();crystal.size=Vector3(0.44,0.64,0.44)
 orb=MeshInstance3D.new();orb.mesh=crystal;orb.material_override=m;orb.position.y=1.3;add_child(orb)
 var tube:=CylinderMesh.new();tube.top_radius=0.035;tube.bottom_radius=0.05;tube.height=4.0;tube.radial_segments=6
 beam=MeshInstance3D.new();beam.mesh=tube;var beam_mat:=StandardMaterial3D.new();beam_mat.albedo_color=Color(target_color,0.13);beam_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;beam_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 beam.material_override=beam_mat;beam.position.y=2.0;add_child(beam)
 label=Label3D.new();set_caption(title);label.font_size=32;label.outline_size=7;label.modulate=Color("#e8f6f4");label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.pixel_size=LABEL_PIXEL_SIZE;label.position.y=2.25;label.no_depth_test=false;add_child(label)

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
 if orb:
  orb.rotate_y(dt*1.6);orb.position.y=1.26+sin(Time.get_ticks_msec()*0.0028)*0.12

func mark_done()->void:
 completed=true
 if ring: ring.visible=false
 if orb: orb.visible=false
 if beam: beam.visible=false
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
 if ring and ring.material_override is StandardMaterial3D:
  var material:StandardMaterial3D=ring.material_override
  var color:=Color("#719fbb") if locked else Color("#60e8bf")
  material.albedo_color=color;material.emission=color
