extends RefCounted
## Meridian Vault — authored dry optical archive. Walkable architecture and
## collision witnesses correspond to actual geometry; no invisible shortcuts.
const Lens=preload("res://world/meridian_archive_lens.gd")
const Layout=preload("res://world/meridian_prism_layout.gd")
const BOUNDS:=Rect2(-62.5,-57,125,114)
const OBJ:Array[Vector3]=[Vector3(-18,.15,20),Vector3(18,.15,4),Vector3(-17,.15,-17),Vector3(0,.15,-33.6),Vector3(0,.15,-50)]
const ENEMIES:Array[Vector3]=[Vector3(-7,.15,30),Vector3(26,.15,17),Vector3(-26,.15,-5),Vector3(32,.15,-25),Vector3(-29,.15,-43),Vector3(0,.15,-43)]
static func _atmosphere(w:Node)->void:
 var env:=Environment.new();env.background_mode=Environment.BG_SKY
 var sky:=Sky.new();var mat:=ProceduralSkyMaterial.new()
 mat.sky_top_color=Color("#11182b");mat.sky_horizon_color=Color("#62576f");mat.ground_bottom_color=Color("#1b2131");mat.ground_horizon_color=Color("#45414e");mat.sun_angle_max=0;sky.sky_material=mat;sky.set_meta("meridian_original_sky",mat)
 env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#c5cce5");env.ambient_light_energy=.37
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.fog_enabled=true;env.fog_density=.0031;env.fog_light_color=Color("#535267");env.fog_sky_affect=.16
 w._sector_environment=env;w._closed_sky=sky
 _apply_dome_profile(w,w.graphics_profile)
 var ambient:=WorldEnvironment.new();ambient.name="MeridianAtmosphere";ambient.environment=env;w._generated.add_child(ambient)
 var sun:=DirectionalLight3D.new();sun.name="MeridianKey";sun.rotation_degrees=Vector3(-29,39,0);sun.light_color=Color("#ffe0b7");sun.light_energy=.71;sun.shadow_enabled=true;sun.directional_shadow_max_distance=65;sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS;w._generated.add_child(sun)
static func _ground(w:Node)->void:
 var mesh:=PlaneMesh.new();mesh.size=Vector2(124,112)
 var node:=MeshInstance3D.new();node.name="ObliquePorcelainFloor";node.mesh=mesh
 var m:=StandardMaterial3D.new();m.albedo_color=Color("#596475");m.metallic=.06;m.roughness=.82;m.uv1_scale=Vector3(15.5,14,1);m.texture_repeat=true
 m.albedo_texture=load("res://assets/environment/finishes/meridian_archival_albedo.png");m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 node.material_override=m;w._meridian_floor_material=m;w._visuals.add_child(node)
 w._box_collision(Vector3(0,-.3,0),Vector3(124,.6,112));w._counts["meridian_floor"]=1
 apply_floor_profile(w,w.graphics_profile)
 # A fine dark transit stripe and segmented copper inlay break the porcelain
 # into authored sightlines rather than one undifferentiated square floor.
 for side in [-1,1]:
  w._box(Vector3(side*4.55,.009,1.0),Vector3(.82,.016,90),"inset")
  for z in range(-43,44,8):
   w._box(Vector3(side*4.55,.024,z),Vector3(.38,.025,3.2),"morning")
 # Three authored radial inlay circles and sparse radial spokes; all underfoot.
 for radius in [8.0,17.6,29.5]:
  for i in range(36):
   var a:=float(i)*TAU/36;var b:=float(i+1)*TAU/36
   w._beam(Vector3(cos(a)*radius,.016,sin(a)*radius),Vector3(cos(b)*radius,.016,sin(b)*radius),.115,"meridian_inlay","cube",.025)
 for i in range(8):
  var angle:=i*TAU/8
  var d:=Vector3(cos(angle),0,sin(angle))
  w._beam(d*7.8+Vector3.UP*.018,d*30.5+Vector3.UP*.018,.07,"morning","cube",.03)
 for dir in [-1,1]:
  for z in range(-45,46,6):
   w._box(Vector3(dir*4.9,.022,z),Vector3(.09,.03,1.4),"secondary")
static func apply_floor_profile(w:Node,profile:String)->void:
 var m:StandardMaterial3D=w._meridian_floor_material
 if m==null:return
 m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if profile=="performance" else BaseMaterial3D.SHADING_MODE_PER_PIXEL
 m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if profile=="performance" else BaseMaterial3D.SPECULAR_SCHLICK_GGX
 m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if profile=="quality" else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 m.normal_enabled=profile=="quality"
 m.normal_texture=load("res://assets/environment/finishes/meridian_archival_normal.png") if m.normal_enabled else null
 m.normal_scale=.38
 m.roughness_texture=load("res://assets/environment/finishes/meridian_archival_rough.png") if m.normal_enabled else null
 _apply_lens_profile(w,profile)
 _apply_dome_profile(w,profile)
## An original baked chart projection. Ambient lighting stays explicitly
## authored; the high panorama is loaded only on the Quality preset.
static func _apply_dome_profile(w:Node,profile:String)->void:
 if not is_instance_valid(w._sector_environment) or not is_instance_valid(w._sector_environment.sky):return
 var sky:Sky=w._sector_environment.sky
 var path:="res://assets/environment/finishes/meridian_dome_projection_quality.png" if profile=="quality" else "res://assets/environment/finishes/meridian_dome_projection.png"
 var texture:=load(path) as Texture2D if ResourceLoader.exists(path) else null
 if not is_instance_valid(texture):
  if sky.has_meta("meridian_original_sky"):sky.sky_material=sky.get_meta("meridian_original_sky")
  return
 var panorama:=sky.sky_material as PanoramaSkyMaterial
 if panorama==null:
  panorama=PanoramaSkyMaterial.new();panorama.panorama=texture;sky.sky_material=panorama
 elif panorama.panorama!=texture:panorama.panorama=texture

## A single decorative mesh well above the physical puzzle. Quality geometry
## is created only on demand and cached; profile changes do not add nodes.
static func _add_archive_lens(w:Node)->void:
 var node:=Lens.new().build()
 node.set_meta("low_mesh",node.mesh);node.set_meta("low_material",node.material_override)
 w._visuals.add_child(node);w._counts["meridian_lens"]=1
 _apply_lens_profile(w,w.graphics_profile)
static func _apply_lens_profile(w:Node,profile:String)->void:
 var node:=w._visuals.get_node_or_null("MeridianArchiveLens") as MeshInstance3D
 if not is_instance_valid(node):return
 if profile=="quality":
  if not node.has_meta("high_mesh"):
   var high:=Lens.new().build(true)
   node.set_meta("high_mesh",high.mesh);node.set_meta("high_material",high.material_override)
   high.free()
  node.mesh=node.get_meta("high_mesh");node.material_override=node.get_meta("high_material")
 else:
  node.mesh=node.get_meta("low_mesh");node.material_override=node.get_meta("low_material")
static func _perimeter(w:Node)->void:
 for side in [-1,1]:
  w._box(Vector3(side*61.2,1.1,0),Vector3(.75,2.2,112),"dark",true)
  w._box(Vector3(0,1.1,side*55.2),Vector3(124,2.2,.75),"dark",true)
  for z in range(-49,50,8):
   w._column(Vector3(side*60.1,1.5,z),1.05,3.0,"meridian_porcelain",false,"octagon")
   w._box(Vector3(side*59.65,1.8,z),Vector3(.12,.62,.30),"morning")
  for x in range(-54,55,12):
   w._column(Vector3(x,1.55,side*54.6),1.3,3.1,"meridian_porcelain",false,"hexagon")
static func _vault_skyline(w:Node)->void:
 # Outside the already collidable perimeter. No walkable collision or optical
 # graph changes: these are the actual outer archive shell and roof ribs.
 for side in [-1,1]:
  var x:float=side*64.7
  w._box(Vector3(x,7.4,0),Vector3(2.4,14.8,112),"dark")
  for i in range(7):
   var z:float=-48.0+i*16.0
   var h:float=13.0+float((i*3+int(side+1))%4)*2.8
   w._box(Vector3(x,7.0,z),Vector3(3.4,14,13.9),"meridian_stone")
   w._box(Vector3(x-side*1.70,6.6,z),Vector3(.30,7.5,9.9),"windowdark")
   w._box(Vector3(x-side*1.87,6.6,z),Vector3(.12,.13,9.4),"meridian_violet")
   for j in [-1,1]:
    w._beam(Vector3(x-side*2.05,2.1,z+j*5.4),Vector3(x-side*1.9,h,z+j*3.9),.52,"meridian_porcelain","cube",.64)
    w._box(Vector3(x-side*1.96,h-.8,z+j*4.0),Vector3(.30,.56,.48),"morning")
   w._box(Vector3(x,14.6,z),Vector3(4.3,.70,14.4),"trim")
   w._box(Vector3(x,h,z),Vector3(3.5,.9,5.4),"meridian_stone")
 # North archive shell: deep repeated shelves, an enormous dark central aperture.
 w._box(Vector3(0,8.8,-59.2),Vector3(124,17.6,2.2),"dark")
 for i in range(-5,6):
  if i==0:continue
  var x:float=i*10.2
  var h:float=10.8+float(abs(i)%3)*2.8
  w._box(Vector3(x,h*.5,-58.0),Vector3(7.8,h,.62),"meridian_stone")
  w._box(Vector3(x,h*.5,-57.6),Vector3(6.8,h-.9,.18),"inset")
  for j in range(3):
   w._box(Vector3(x,2.0+j*2.25,-57.40),Vector3(5.9,.18,.10),"trim")
  w._box(Vector3(x-2.45,4.25,-57.29),Vector3(.13,4.5,.12),"meridian_violet")
  w._box(Vector3(x,h+.14,-58.0),Vector3(8.15,.44,.94),"meridian_porcelain")
 # Three high shallow structural ribs create a recognisable vault silhouette.
 for z in [32.0,0.0,-33.0]:
  var prior:=Vector3(-63,11.0,z)
  for i in range(1,13):
   var t:=float(i)/12.;var at:=Vector3(lerpf(-63,63,t),11.0+15.0*sin(t*PI),z)
   w._beam(prior,at,.94,"meridian_stone","cube",1.55)
   w._beam(prior+Vector3(0,-.42,.78),at+Vector3(0,-.42,.78),.12,"meridian_inlay","cube",.15)
   prior=at
 w._counts["vault_shell"]=1

static func _observatory(w:Node,at:Vector3,number:int)->void:
 w._column(at+Vector3.UP*.55,6.3,1.1,"dark",true,"octagon")
 w._column(at+Vector3.UP*4.7,3.75,8.3,"meridian_porcelain",false,"octagon")
 w._column(at+Vector3.UP*9.12,5.25,.6,"trim",false,"octagon")
 w._column(at+Vector3.UP*11.2,3.8,3.8,"meridian_stone",false,"tapered")
 for i in range(6):
  var a:=i*TAU/6
  var d:=Vector3(cos(a),0,sin(a))
  w._beam(at+d*2.7+Vector3.UP*.8,at+d*1.7+Vector3.UP*8.7,.43,"trim","octagon")
  w._beam(at+d*1.82+Vector3.UP*2.0,at+d*1.82+Vector3.UP*7.8,.12,"meridian_violet")
 w._ring(at+Vector3.UP*12.3,5.6,"meridian_inlay",false)
 w._box(at+Vector3(0,3.1,1.9),Vector3(1.6,.65,.12),"inset")
 w._label("OBSERVATORY %02d"%number,at+Vector3(0,3.2,2.0),.32,"symbol")
static func _timeline_stack(w:Node,at:Vector3,side:int)->void:
 # Three staggered, actual walk-around stone stacks with fine etched seams.
 for i in range(3):
  var x:float=at.x+float(side)*i*2.6
  var h:float=4.7+i*.62
  w._box(Vector3(x,h*.5,at.z),Vector3(1.85,h,7.0),"meridian_stone",true,Vector3(0,.12*side,0))
  w._box(Vector3(x,h*.5,at.z+3.4),Vector3(1.68,h-1.1,.22),"meridian_porcelain",false,Vector3(0,.12*side,0))
  for row in range(4):
   w._box(Vector3(x,h*.18+row*h*.17,at.z+3.63),Vector3(1.36,.045,.045),"meridian_violet")
static func _archive_chamber(w:Node)->void:
 # North landmark: high ring structure with open central arena. Columns are
 # outside optical routes; the central receiver approach is not obstructed.
 for side in [-1,1]:
  var x:float=side*23
  w._column(Vector3(x,3.7,-47.5),3.3,7.4,"meridian_stone",true,"octagon")
  w._column(Vector3(x,7.65,-47.5),3.9,.5,"meridian_porcelain",false,"octagon")
  w._beam(Vector3(x,7.9,-47.5),Vector3(side*14,13.2,-47.5),.65,"trim","octagon")
 for i in range(20):
  var a:=float(i)*PI/20.0;var b:=float(i+1)*PI/20.0
  w._beam(Vector3(cos(a)*14,9.0+sin(a)*9,-47.5),Vector3(cos(b)*14,9.0+sin(b)*9,-47.5),.52,"meridian_porcelain","cube",.72)
  w._beam(Vector3(cos(a)*12.9,9+sin(a)*8.3,-47.3),Vector3(cos(b)*12.9,9+sin(b)*8.3,-47.3),.10,"meridian_violet")
 w._label("MERIDIAN ARCHIVE  /  08",Vector3(0,8.9,-46.9),.66,"symbol")
 # Two real protective pylons beyond route graph, not decorative shield walls.
 for x in [-28.0,29.0]:
  w._box(Vector3(x,.9,-43),Vector3(2.9,1.8,3.0),"dark",true)
  w._box(Vector3(x,1.81,-43),Vector3(3.1,.12,3.2),"trim")
static func _signal_foundations(w:Node)->void:
 for id in Layout.POINTS:
  var p:Vector3=Layout.POINTS[id]
  var controls:=Layout.PORTS.has(id)
  var radius:=1.36 if controls else .80
  w._column(Vector3(p.x,.38,p.z),radius,.76,"meridian_stone",true,"hexagon")
  w._column(Vector3(p.x,.84,p.z),radius*.75,.18,"meridian_porcelain",false,"hexagon")
  w._column(Vector3(p.x,1.2,p.z),.22,.64,"trim")
  w._column(Vector3(p.x,1.53,p.z),.42,.06,"morning")
  if controls:
   for i in range(3):
    var d:=Layout.direction(id,i)
    w._beam(Vector3(p.x,.032,p.z)+d*.95,Vector3(p.x,.032,p.z)+d*2.7,.05,"meridian_inlay")
static func populate(w:Node)->Dictionary:
 _atmosphere(w);_ground(w);_perimeter(w);_vault_skyline(w);_add_archive_lens(w)
 for i in range(6):
  var side:float=-1 if i%2==0 else 1
  _observatory(w,Vector3(side*48,0,35-float(i/2)*31),i+1)
 for side in [-1,1]:
  _timeline_stack(w,Vector3(side*43,0,6),side)
  _timeline_stack(w,Vector3(side*43,0,-23),side)
 _archive_chamber(w);_signal_foundations(w)
 # A separate archive reading alcove, not on top of the required receiver.
 w._column(Vector3(29,.38,-23),1.15,.76,"meridian_stone",true,"hexagon")
 w._column(Vector3(29,.83,-23),1.04,.14,"meridian_porcelain",false,"hexagon")
 w._box(Vector3(29,1.01,-23),Vector3(.65,.22,.40),"meridian_violet",false,Vector3(-.14,0,0))
 for i in range(12):
  var p:Vector3=[Vector3(-37,.15,47),Vector3(36,.15,47),Vector3(-42,.15,13),Vector3(40,.15,23),Vector3(-39,.15,-4),Vector3(39,.15,-4),Vector3(-38,.15,-20),Vector3(40,.15,-19),Vector3(-37,.15,-45),Vector3(38,.15,-47),Vector3(-8,.15,11),Vector3(8,.15,-10)][i]
  w._cache(p,i,7)
 w._counts["prism_junctions"]=3
 return {"spawn":Vector3(0,.15,47),"objective_positions":OBJ.duplicate(),"echo_position":Vector3(28,.15,-21),"enemy_positions":ENEMIES.duplicate(),"bounds":BOUNDS,"sector_name":"Meridian Vault","sector_code":"MV–08","landmark":"Meridian Archive","landmarks":["Arrival Court","Observatory Ring","Archive Junctions","Meridian Chamber"]}
