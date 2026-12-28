extends RefCounted
## Iteration Foundry sector builder. Three deliberately different maintenance
## bulkheads are real solid geometry; Foldframe is needed for low headroom.
## No progress grants, teleport, player/collider workarounds, or copied art.
const BOUNDS:=Rect2(-72,-64,144,128)
const DOCKS:=[{"x":-15.0,"z":18.0,"code":"I · COMPRESSION","ar":"١ · الضغط"},{"x":16.0,"z":-16.0,"code":"II · RECALIBRATION","ar":"٢ · المعايرة"},{"x":-8.0,"z":-39.0,"code":"III · PERSISTENCE","ar":"٣ · الاستمرار"}]
const OPENING_WIDTH:=3.4
const CLEARANCE:=1.20
const CONSOLES:=[Vector3(-19,.15,-51.0),Vector3(19,.15,-51.0)]
const INNER_HALF:=68.0
const CRADLE_POS:=Vector3(-35.0,0,34.0)
const OBJ:Array[Vector3]=[Vector3(-15,.15,14.5),Vector3(16,.15,-19.5),Vector3(-8,.15,-42.5),Vector3(13,.15,-53),Vector3(5,.15,-57)]
const ENEMIES:Array[Vector3]=[Vector3(-28,.15,37),Vector3(25,.15,35),Vector3(-21,.15,-1),Vector3(25,.15,-3),Vector3(-27,.15,-49),Vector3(9,.15,-51)]

static func _atmosphere(w:Node)->void:
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#08121f")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#a4c3d2");env.ambient_light_energy=.42
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.fog_enabled=true;env.fog_density=.0038;env.fog_light_color=Color("#162331")
 var world_env:=WorldEnvironment.new();world_env.environment=env;world_env.name="FoundryHaze";w._generated.add_child(world_env);w._sector_environment=env
 var key:=DirectionalLight3D.new();key.light_color=Color("#f2ddc8");key.light_energy=.90;key.rotation_degrees=Vector3(-47,25,0);key.shadow_enabled=true;key.directional_shadow_max_distance=54;w._generated.add_child(key)

static func _floor(w:Node)->void:
 w._box_collision(Vector3(0,-.30,0),Vector3(136,.60,124))
 w._box(Vector3(0,-.32,0),Vector3(136,.58,124),"foundry_deck")
 # A single opaque tile plane with authored metre UVs. The collision is
 # exactly the original box; nothing changes the body or support geometry.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for vertex:Vector3 in [Vector3(-68,0,-62),Vector3(68,0,-62),Vector3(68,0,62),Vector3(-68,0,-62),Vector3(68,0,62),Vector3(-68,0,62)]:
  st.set_normal(Vector3.UP);st.set_uv(Vector2((vertex.x+68)*.44,(vertex.z+62)*.44));st.add_vertex(vertex)
 st.generate_tangents()
 var node:=MeshInstance3D.new();node.name="FoundryPlanarFloor";node.mesh=st.commit()
 var mat:=StandardMaterial3D.new();mat.resource_name="FoundryOpaqueTile";mat.albedo_color=Color.WHITE;mat.roughness=.74;mat.metallic=.13
 mat.texture_repeat=true;mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 w._foundry_floor_material=mat;apply_floor_profile(w,w.graphics_profile)
 node.material_override=mat;w._visuals.add_child(node);node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Painted conductor lanes: track geometry, not extra collision.
 for x in [-15.0,16.0,-8.0]:
  w._box(Vector3(x-.9,.015,0),Vector3(.08,.024,122),"foundry_amber")
  w._box(Vector3(x+.9,.015,0),Vector3(.08,.024,122),"foundry_amber")
 for z in range(-58,60,8):
  w._box(Vector3(0,.017,float(z)),Vector3(135,.018,.10),"inset")
 for side in [-1,1]:
  for z in range(-54,56,10):
   w._box(Vector3(55*side,.026,float(z)),Vector3(15,.025,7.8),"foundry_slate")
   w._box(Vector3(54*side,.042,float(z)),Vector3(13,.016,.10),"trim")
 # Physical perimeter: wall and visible top trim align.
 for side in [-1,1]:
  w._box(Vector3(float(side)*68,4,0),Vector3(1.0,8,124),"dark",true)
  w._box(Vector3(0,4,float(side)*62),Vector3(136,8,1.0),"dark",true)
  for z in range(-52,55,12):
   w._box(Vector3(float(side)*66.8,4,float(z)),Vector3(1.5,8,2.2),"foundry_slate")
   w._box(Vector3(float(side)*65.8,5,float(z)),Vector3(.20,4.5,.8),"cool")

static func apply_floor_profile(w:Node,profile:String)->void:
 var mat:StandardMaterial3D=w._foundry_floor_material
 if mat==null:return
 var low:=profile=="performance";var high:=profile=="quality"
 mat.albedo_texture=load("res://assets/environment/finishes/iteration_foundry_mobile.png" if low else "res://assets/environment/finishes/iteration_foundry_albedo.png")
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
 mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if low else BaseMaterial3D.SPECULAR_SCHLICK_GGX
 mat.normal_enabled=high;mat.normal_texture=load("res://assets/environment/finishes/iteration_foundry_normal.png") if high else null;mat.normal_scale=.42
 mat.roughness_texture=load("res://assets/environment/finishes/iteration_foundry_rough.png") if high else null
 mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED

static func _gantry(w:Node,z:float,variant:int)->void:
 # Large overhead mechanical architecture frames routes rather than filling
 # the walkable path with decorative colliders. Support pillars only on sides.
 var h:=11.0+float(variant)*1.65
 for side in [-1,1]:
  var sign_:=float(side)
  w._box(Vector3(sign_*37,h*.5,z),Vector3(1.9,h,2.0),"foundry_slate",true)
  w._box(Vector3(sign_*37,h*.78,z+1.12),Vector3(.22,4.0,.19),"cool")
  w._beam(Vector3(sign_*37,h,z),Vector3(sign_*23,h+2.5,z),.64,"foundry_bronze")
  w._beam(Vector3(sign_*23,h+2.5,z),Vector3(0,h+2.5,z),.64,"foundry_bronze")
  w._beam(Vector3(sign_*37,h-1.3,z),Vector3(sign_*21,h-.9,z),.39,"trim")
 for x in range(-32,33,8):
  var px:=float(x)
  w._beam(Vector3(px,h-.8,z),Vector3(px+4,h+2.4,z),.19,"trim")
  w._box(Vector3(px+2,h-.35,z),Vector3(3.2,.18,1.45),"foundry_slate")
  w._box(Vector3(px+2,h-.52,z+.12),Vector3(2.5,.09,.19),"foundry_amber" if variant==0 else "cool")
 w._box(Vector3(0,h-1.35,z),Vector3(74,.43,1.0),"dark")
 # Clear, non-luminous suspended counterweights contrast with bright rails.
 for side in [-1,1]:
  var sx:=float(side)*(8.+variant*3)
  w._column(Vector3(sx,h-1.9,z),1.8,1.2,"foundry_bronze",false,"octagon")
  w._column(Vector3(sx,h-2.65,z),.65,.9,"trim",false,"cylinder")
 w._counts["foundry_gantry_"+str(variant+1)]=1

static func _rack(w:Node,at:Vector3,serial:int)->void:
 # A suspended repair rack is visibly different from the press and wells.
 w._box(at+Vector3(0,.24,0),Vector3(7.0,.48,5.0),"dark",true)
 for side in [-1,1]:
  var sx:=float(side)*2.9
  w._box(at+Vector3(sx,3.0,0),Vector3(.27,6.0,4.7),"foundry_slate")
  w._beam(at+Vector3(sx,.5,-2.1),at+Vector3(sx,5.8,2.1),.20,"trim")
 for i in range(4):
  var y:=1.1+i*1.32
  w._box(at+Vector3(0,y,0),Vector3(5.7,.19,4.5),"foundry_bronze")
  for slot in range(3):
   var px:float=(slot-1)*1.65
   w._box(at+Vector3(px,y+.32,.20),Vector3(1.10,.45,.79),"foundry_slate")
   w._box(at+Vector3(px,y+.45,.64),Vector3(.43,.09,.04),"cool" if (slot+i)%3==0 else "foundry_amber")
 w._label("REPAIR RACK  %02d"%serial,at+Vector3(0,6.25,2.45),.32,"symbol")


static func _upper_hull(w:Node)->void:
 # The foundry is a ship interior: a ribbed roof, dark upper hull and an
 # asymmetric skylight feed visual depth without adding playable obstructions.
 for side in [-1,1]:
  var sign_:=float(side)
  w._box(Vector3(sign_*67,12.2,0),Vector3(1.2,8.4,124),"foundry_ink")
  w._box(Vector3(sign_*42,15.8,0),Vector3(49,.65,124),"foundry_ink")
  w._box(Vector3(sign_*17.2,15.63,0),Vector3(.35,.34,124),"foundry_amber")
  for z in range(-54,55,12):
   var pz:=float(z)
   w._beam(Vector3(sign_*66,8.9,pz),Vector3(sign_*46,15.35,pz),.64,"foundry_slate")
   w._beam(Vector3(sign_*46,15.35,pz),Vector3(sign_*18,15.35,pz),.47,"foundry_slate")
   w._box(Vector3(sign_*66.2,11.3,pz),Vector3(.45,3.4,6.9),"foundry_oxide")
   w._box(Vector3(sign_*65.9,11.3,pz),Vector3(.12,.20,5.6),"foundry_amber")
 for z in [-62.0,62.0]:
  w._box(Vector3(0,12.4,z),Vector3(134,8.8,1.1),"foundry_ink")
  w._box(Vector3(0,9.7,z-sign(z)*.65),Vector3(133,.36,.30),"foundry_oxide")
 for z in range(-52,54,13):
  var pz:=float(z)
  w._box(Vector3(0,16.1,pz),Vector3(35,.54,1.14),"foundry_slate")
  w._box(Vector3(0,15.76,pz),Vector3(24,.15,.28),"cool")
 w._counts["foundry_upper_hull"]=1

static func _wall_panel(w:Node,x:float,z:float,s:int,serial:int)->void:
 var front:=z+float(s)*1.72
 w._foundry_panel_box(Vector3(x,3.8,front),Vector3(8.8,6.3,.14),"foundry_ink",s)
 w._foundry_panel_box(Vector3(x,3.9,front+float(s)*.13),Vector3(8.3,5.6,.12),"foundry_slate",s)
 w._foundry_panel_box(Vector3(x,6.25,front+float(s)*.22),Vector3(8.1,.34,.16),"foundry_oxide",s)
 w._foundry_panel_box(Vector3(x,1.28,front+float(s)*.22),Vector3(8.1,.32,.16),"foundry_bronze",s)
 if serial==0:
  for i in range(3):
   w._foundry_panel_box(Vector3(x+(i-1)*2.0,4.0,front+float(s)*.25),Vector3(1.25,3.2,.13),"foundry_ink",s)
   w._foundry_panel_box(Vector3(x+(i-1)*2.0,4.7,front+float(s)*.34),Vector3(.72,1.25,.08),"cool",s)
 elif serial==1:
  for i in range(5):
   w._foundry_panel_box(Vector3(x+(i-2)*1.4,3.8,front+float(s)*.24),Vector3(.44,3.6,.18),"trim",s)
  w._foundry_panel_box(Vector3(x,2.3,front+float(s)*.32),Vector3(7,.18,.10),"foundry_amber",s)
 else:
  w._foundry_panel_box(Vector3(x,3.9,front+float(s)*.23),Vector3(6.8,3.4,.14),"foundry_ink",s)
  for i in range(5):
   w._foundry_panel_box(Vector3(x+(i-2)*1.02,3.85+sin(i*1.8)*.49,front+float(s)*.32),Vector3(.17,1.3,.10),"cool",s)

static func _bulkhead(w:Node,row:Dictionary,serial:int)->void:
 var x:float=row.x;var z:float=row.z
 var half:=OPENING_WIDTH*.5;var left_edge:=x-half;var right_edge:=x+half
 # Solid left/right panels close every bypass through the dividing wall.
 var lw:=left_edge+INNER_HALF;var rw:=INNER_HALF-right_edge
 w._box(Vector3(-INNER_HALF+lw*.5,3.8,z),Vector3(lw,7.6,3.4),"foundry_slate",true)
 w._box(Vector3(right_edge+rw*.5,3.8,z),Vector3(rw,7.6,3.4),"foundry_slate",true)
 # This exact underside is the traversal challenge.
 w._box(Vector3(x,(7.6+CLEARANCE)*.5,z),Vector3(OPENING_WIDTH,7.6-CLEARANCE,3.4),"foundry_slate",true)
 # Visual arch translates physically kept geometry into readable service bay.
 for sign_ in [-1,1]:
  var s:=float(sign_)
  w._box(Vector3(x+s*(half+.21),1.36,z+1.80),Vector3(.37,2.72,.30),"foundry_bronze")
  w._box(Vector3(x+s*(half+.13),.70,z+2.0),Vector3(.18,1.10,.1),"foundry_amber")
  w._box(Vector3(x+s*(half+.32),1.65,z-1.80),Vector3(.58,3.3,.30),"trim")
  w._beam(Vector3(x+s*(half+.30),2.3,z+1.80),Vector3(x+s*3.6,4.4,z+1.80),.28,"foundry_bronze")
 w._box(Vector3(x,1.38,z+1.82),Vector3(OPENING_WIDTH+.8,.32,.30),"foundry_bronze")
 w._box(Vector3(x,.035,z+2.1),Vector3(OPENING_WIDTH,.026,.13),"foundry_amber")
 w._label(str(row.code),Vector3(x,3.0,z+1.76),.38,"symbol")
 w._label(str(row.ar),Vector3(x,2.55,z+1.77),.28,"symbol")
 # Individual bulkhead silhouettes: piston cage, hex rings, stepped brackets.
 if serial==0:
  for side in [-1,1]:
   w._column(Vector3(x+float(side)*4.9,3.05,z+2.5),1.5,6.1,"foundry_bronze",false,"octagon")
   w._column(Vector3(x+float(side)*4.9,3.05,z+2.5),.68,5.0,"trim",false,"cylinder")
 elif serial==1:
  for d in [7.4,9.2,11.2]:w._ring(Vector3(x,4.2,z+1.85),float(d),"foundry_bronze",true)
 else:
  for i in range(3):
   var extent:=4.8+float(i)*1.3
   w._box(Vector3(x,3.1+i*1.3,z+1.85),Vector3(extent,.38,.30),"foundry_bronze")
 for i in range(-60,61,12):
  if absf(float(i)-x)<7:continue
  for side in [-1,1]:_wall_panel(w,float(i),z,side,serial)
 w._counts["foundry_bulkhead_"+str(serial+1)]=1

static func _press(w:Node,at:Vector3,n:int)->void:
 # Gantry footprint confined to side courts, central route stays real.
 var base:=at+Vector3(0,.46,0)
 w._box(base,Vector3(12,.92,8),"foundry_slate",true)
 for side in [-1,1]:
  var sx:=float(side)
  w._box(at+Vector3(sx*5.1,4.6,0),Vector3(1.6,9.2,3.5),"dark",true)
  w._column(at+Vector3(sx*3.6,5.5,.3),.80,6.0,"trim",false,"cylinder")
  w._column(at+Vector3(sx*3.6,7.6,.3),1.8,2.6,"foundry_bronze",false,"octagon")
 w._box(at+Vector3(0,9.35,0),Vector3(12.8,1.0,4.8),"foundry_slate")
 w._box(at+Vector3(0,5.9,.15),Vector3(6.9,.85,4.1),"foundry_bronze")
 w._box(at+Vector3(0,5.31,.15),Vector3(5.7,.25,3.4),"dark")
 w._box(at+Vector3(0,4.9,2.10),Vector3(5.3,.18,.12),"foundry_amber")
 for i in range(3):
  w._box(at+Vector3(-2.5+2.5*i,.99,0),Vector3(1.9,.20,5.8),"trim")
 w._label("PRESS  %02d"%n,at+Vector3(0,8.8,2.45),.44,"symbol")

static func _memory_column(w:Node,at:Vector3,n:int)->void:
 w._column(at+Vector3(0,.35,0),4.8,.70,"foundry_slate",true,"octagon")
 w._column(at+Vector3(0,4.1,0),3.4,7.0,"windowdark",false,"octagon")
 for y in [1.0,4.1,7.4]:
  w._column(at+Vector3(0,float(y),0),3.8,.18,"foundry_bronze",false,"octagon")
 for i in range(6):
  var angle:=TAU*float(i)/6.0
  var p:=at+Vector3(cos(angle)*1.82,4.1,sin(angle)*1.82)
  w._box(p,Vector3(.13,6.4,.13),"cool")
 w._label("CHASSIS / %02d"%n,at+Vector3(0,2.2,2.02),.31,"symbol")

static func _archive(w:Node)->void:
 # Distinct, large nested assembly ring; a single landmark, not tiled boxes.
 w._box(Vector3(0,5.8,-60.1),Vector3(30,11.6,1),"foundry_slate",true)
 for size in [20.0,16.4,12.6]:
  w._ring(Vector3(0,9.0,-58.9),float(size),"foundry_bronze",true)
 for i in range(12):
  var a:=TAU*float(i)/12
  var p:=Vector3(cos(a)*9,9.0+sin(a)*8,-58.65)
  w._beam(p,Vector3(cos(a)*6.4,9.0+sin(a)*5.7,-58.65),.43,"trim")
 w._column(Vector3(0,3.2,-55.2),4.2,6.3,"dark",true,"octagon")
 w._column(Vector3(0,6.6,-55.2),5.2,.32,"foundry_bronze",false,"octagon")
 w._box(Vector3(0,4.4,-52.95),Vector3(1.6,2.1,.14),"cool")
 w._label("TEMPLATE ARCHIVE",Vector3(0,8.9,-58.5),.70,"symbol")

## Original narrative landmark, independent from original static batch list.
## Physical bounds are authored separately and maintained across profile swaps.
static func apply_cradle_profile(w:Node,profile:String)->void:
 var low:=profile=="performance"
 if is_instance_valid(w._foundry_cradle) and w._foundry_cradle_low==low:return
 var path:="res://assets/environment/models/iteration_cradle_mobile.glb" if low else "res://assets/environment/models/iteration_cradle.glb"
 var pack:=load(path) as PackedScene if ResourceLoader.exists(path) else null
 if not is_instance_valid(pack):return
 var next:=pack.instantiate() as Node3D
 if not is_instance_valid(next):return
 next.name="IterationCradle";next.position=CRADLE_POS
 if low:
  for part in next.find_children("*","MeshInstance3D",true,false):part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if is_instance_valid(w._foundry_cradle):w._visuals.remove_child(w._foundry_cradle);w._foundry_cradle.queue_free()
 w._visuals.add_child(next);w._foundry_cradle=next;w._foundry_cradle_low=low

static func _iteration_cradle(w:Node)->void:
 var count:int=w._static.get_child_count()
 w._cyl_collision(CRADLE_POS+Vector3(0,.35,0),3.24,.70)
 w._box_collision(CRADLE_POS+Vector3(0,2.32,.05),Vector3(2.62,3.28,1.50))
 for i in range(count,w._static.get_child_count()):w._static.get_child(i).set_meta("foundry_cradle",true)
 apply_cradle_profile(w,w.graphics_profile)
 w._label("CHASSIS / XVIII",CRADLE_POS+Vector3(0,4.27,.75),.36,"symbol")
 w._label("الهيكل الثامن عشر",CRADLE_POS+Vector3(0,3.98,.76),.23,"symbol")
 var ring:=TorusMesh.new();ring.inner_radius=.18;ring.outer_radius=.205;ring.rings=20;ring.ring_segments=4
 var node:=MeshInstance3D.new();node.name="CradleRecoveredSignal";node.mesh=ring;node.position=CRADLE_POS+Vector3(.1,2.88,.94);node.rotation.x=PI*.5;node.material_override=w._materials["cool"];node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.hide()
 w._visuals.add_child(node);w._foundry_cradle_signal=node
 w._counts["foundry_cradle"]=1

static func _service_shelter(w:Node,at:Vector3,serial:int)->void:
 # Low maintenance cell: accessible only in the transformed stance.
 var cx:=at.x
 w._box(Vector3(cx,1.47,-49.0),Vector3(5.2,.54,5.6),"foundry_bronze",true)
 w._box(Vector3(cx,1.82,-49.0),Vector3(5.1,.17,5.4),"foundry_slate")
 for side in [-1,1]:
  w._box(Vector3(cx+float(side)*2.45,.60,-49.0),Vector3(.30,1.2,5.6),"dark",true)
  w._box(Vector3(cx+float(side)*2.39,.52,-46.26),Vector3(.15,1.04,.12),"foundry_amber")
 w._box(Vector3(cx,.60,-51.65),Vector3(5.0,1.2,.30),"dark",true)
 w._box(Vector3(cx,.74,-51.43),Vector3(1.6,.70,.12),"foundry_slate")
 w._box(Vector3(cx,.75,-51.34),Vector3(1.2,.30,.06),"cool")
 w._label("SERVICE  %02d"%serial,Vector3(cx,2.05,-46.13),.31,"symbol")
 w._counts["foundry_service_cells"]=int(w._counts.get("foundry_service_cells",0))+1

static func populate(w:Node)->Dictionary:
 _atmosphere(w);_floor(w);_upper_hull(w)
 for i in range(DOCKS.size()):_bulkhead(w,DOCKS[i],i)
 for side in [-1,1]:
  for i in range(2):_press(w,Vector3(float(side)*44,0,46.0-15*i),i+1 if side==-1 else i+3)
  for i in range(4):_memory_column(w,Vector3(float(side)*40,0,8.0-7.0*i),i+1 if side==-1 else i+5)
 for i in range(3):_gantry(w,[42.0,0.0,-27.0][i],i)
 for i in range(4):_rack(w,[Vector3(-54,0,4),Vector3(54,0,4),Vector3(-54,0,-30),Vector3(54,0,-30)][i],i+1)
 _archive(w);_iteration_cradle(w)
 for i in CONSOLES.size():_service_shelter(w,CONSOLES[i],i+1)
 w._counts["foundry_low_ducts"]=3
 return {"spawn":Vector3(0,.15,56),"objective_positions":OBJ.duplicate(),"echo_position":Vector3(32,.15,-44.8),"enemy_positions":ENEMIES.duplicate(),"bounds":BOUNDS,"sector_name":"Iteration Foundry","sector_code":"IF–10","landmark":"Template Archive","landmarks":["Compression Press","Recalibration Wells","Persistence Duct","Template Archive"]}
