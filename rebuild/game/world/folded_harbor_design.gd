extends RefCounted
## The Folded Harbor: walkable industrial terraces divided by actual flooded
## channels. Bridge sockets are the only accessible crossing locations.
const WATER=preload("res://assets/environment/harbor_water.gdshader")
const SKY=preload("res://assets/environment/harbor_sky.gdshader")
const BOUNDS:=Rect2(-59,-55,118,110)
const DECK_TOP:=.15
const SOCKETS:=[
 {"id":"span_a","type":"span","socket":Vector3(-17,.15,23.4),"survey":Vector3(-17,.15,11.2),"center":Vector3(-17,-.12,18),"size":Vector3(5.2,.54,8.48),"gates":[Vector3(-17,.91,22.18),Vector3(-17,.91,13.82)]},
 {"id":"span_b","type":"span","socket":Vector3(20,.15,-8.6),"survey":Vector3(20,.15,-20.8),"center":Vector3(20,-.12,-14),"size":Vector3(5.2,.54,8.48),"gates":[Vector3(20,.91,-9.82),Vector3(20,.91,-18.18)]},
 {"id":"cover_a","type":"cover","socket":Vector3(-7,.15,-30),"survey":Vector3.ZERO,"center":Vector3(-7,1.05,-33),"size":Vector3(3.7,1.8,.62),"gates":[]},
 {"id":"cover_b","type":"cover","socket":Vector3(8,.15,-39),"survey":Vector3.ZERO,"center":Vector3(8,1.05,-42),"size":Vector3(3.7,1.8,.62),"gates":[]}
]
const OBJ:Array[Vector3]=[Vector3(-17,.15,23.4),Vector3(20,.15,-8.6),Vector3(0,.15,-36),Vector3(-38,.15,-28),Vector3(0,.15,-48)]
const ENEMIES:Array[Vector3]=[Vector3(21,.30,32),Vector3(-31,.30,2),Vector3(33,.30,-2),Vector3(29,.30,-37),Vector3(-28,.30,-34),Vector3(0,.30,-36)]

static func _atmosphere(w:Node)->void:
 var e:=Environment.new();e.background_mode=Environment.BG_SKY
 var sky:=Sky.new();var mat:=ShaderMaterial.new();mat.shader=SKY;sky.sky_material=mat;e.sky=sky
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#99c8ca");e.ambient_light_energy=.48
 e.tonemap_mode=Environment.TONE_MAPPER_FILMIC;e.fog_enabled=true;e.fog_light_color=Color("#5a979d");e.fog_density=.0045;e.fog_sky_affect=.12
 w._sector_environment=e;w._closed_sky=sky
 var env:=WorldEnvironment.new();env.environment=e;w._generated.add_child(env)
 var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-29,-48,0);light.light_color=Color("#ffdcb0");light.light_energy=.72;light.shadow_enabled=true;light.directional_shadow_max_distance=56;light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 w._generated.add_child(light)
 var lower:=PlaneMesh.new();lower.size=Vector2(196,190)
 var water:=MeshInstance3D.new();water.name="TidalWater";water.mesh=lower
 var surface:=ShaderMaterial.new();surface.shader=WATER;water.material_override=surface;water.position.y=-1.12;water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 w._visuals.add_child(water)
 # Actual submerged bed. The two channels are not an invisible flat plane.
 w._box_collision(Vector3(0,-3.25,0),Vector3(118,.45,110))

## Shared world-scale authored surface across the three real deck colliders.
## One mesh contains the entire three visible dock slabs (not an overlay over
## their top faces). World-scale UVs, no overdraw from duplicate geometry.
static func _deck_finish(w:Node)->void:
 var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ranges:=[Vector2(22,54),Vector2(-10,14),Vector2(-54,-18)]
 var tint:=[Color("#e6f1ed"),Color("#d5d6bd"),Color("#b7d7e1")]
 var box:=BoxMesh.new();box.size=Vector3.ONE
 var arrays:=box.surface_get_arrays(0)
 var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 for i in ranges.size():
  var z:Vector2=ranges[i]
  var size:=Vector3(114,1.2,z.y-z.x)
  var center:=Vector3(0,-.45,(z.y+z.x)*.5)
  for j in indices:
   var v:=center+vertices[j]*size;var n:=normals[j]
   var coord:=Vector2(v.x,v.z) if absf(n.y)>.5 else (Vector2(v.z,v.y) if absf(n.x)>.5 else Vector2(v.x,v.y))
   var color:Color=tint[i] if n.y>.5 else tint[i].darkened(.28)
   mesh.set_normal(n);mesh.set_uv(coord*.25);mesh.set_color(color);mesh.add_vertex(v)
 w._counts["instances"]+=3
 w._counts["deck_mesh_instances"]=3
 mesh.generate_tangents()
 var node:=MeshInstance3D.new();node.name="HarborDeckFinish";node.mesh=mesh.commit();node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat:=StandardMaterial3D.new();mat.resource_name="Harbor deck authored world-scale finish";mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true
 mat.albedo_texture=load("res://assets/environment/finishes/harbor_deck_albedo.png")
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 mat.texture_repeat=true;mat.roughness=.82;mat.metallic=.12
 node.material_override=mat;w._harbor_deck_material=mat;w._visuals.add_child(node)
 apply_deck_profile(w,w.graphics_profile)

static func apply_deck_profile(w:Node,profile:String)->void:
 var m:StandardMaterial3D=w._harbor_deck_material
 if m==null:return
 var mobile:=profile=="performance"
 m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if mobile else BaseMaterial3D.SHADING_MODE_PER_PIXEL
 m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if mobile else BaseMaterial3D.SPECULAR_SCHLICK_GGX
 m.normal_enabled=profile=="quality";m.normal_texture=load("res://assets/environment/finishes/harbor_deck_normal.png") if m.normal_enabled else null
 m.roughness_texture=load("res://assets/environment/finishes/harbor_deck_rough.png") if profile=="quality" else null

static func _deck(w:Node,z0:float,z1:float)->void:
 var center:=(z0+z1)*.5
 var span:=z1-z0
 w._box_collision(Vector3(0,-.45,center),Vector3(114,1.2,span))
 # A visible thick concrete/ceramic outer wall and dock reinforcement under it.
 for side in [-1,1]:
  var z:=z0 if side<0 else z1
  w._box(Vector3(0,-.77,z+side*.08),Vector3(114,.48,.26),"harbor_trim")
  for x in range(-54,55,6):
   w._box(Vector3(x,-1.12,z+side*.18),Vector3(.48,1.52,.52),"harbor_edge")
 # Long etched seams align to the actual deck, not a repetitive raised grid.
 for x in range(-48,49,12):
  w._box(Vector3(x,DECK_TOP+.012,center),Vector3(.055,.024,span-.35),"inset")
 for z in range(ceili(z0+3),floori(z1-2),6):
  w._box(Vector3(0,DECK_TOP+.014,z),Vector3(110,.025,.048),"harbor_trim")
 # Side parapets and thick steel mooring posts establish the scale.
 for side in [-1,1]:
  var x:=float(side)*56
  w._box(Vector3(x,DECK_TOP+.67,center),Vector3(.65,1.34,span),"harbor_edge",true)
  for z in range(ceili(z0+2),floori(z1),8):
   w._column(Vector3(x,DECK_TOP+1.18,z),.95,2.1,"harbor_trim",false,"octagon")
   w._box(Vector3(x-float(side)*.42,DECK_TOP+1.3,z),Vector3(.12,.30,.38),"signal_green")

static func _gap_rail(w:Node,edge:float,crossing:float)->void:
 var left_end:=crossing-2.70;var right_start:=crossing+2.70
 for range_:Vector2 in [Vector2(-56,left_end),Vector2(right_start,56)]:
  var mid:=(range_.x+range_.y)*.5;var width:=range_.y-range_.x
  w._box(Vector3(mid,.86,edge),Vector3(width,1.43,.34),"harbor_edge",true)
  w._box(Vector3(mid,1.59,edge),Vector3(width,.12,.58),"harbor_trim")
  for x in range(ceili(range_.x+2),floori(range_.y),5):
   w._box(Vector3(x,.88,edge),Vector3(.22,1.42,.56),"harbor_trim")
   w._box(Vector3(x,.91,edge+.21),Vector3(.15,.3,.09),"signal_green")

static func _tide_pylon(w:Node,at:Vector3,serial:int)->void:
 # Asymmetric tapered sea-water pumping towers with internal dark optical
 # windows, lower buttress feet and crown fins.
 w._column(at+Vector3.UP*.63,4.5,1.26,"harbor_edge",true,"octagon")
 w._column(at+Vector3.UP*4.8,3.25,8.4,"harbor_body",false,"octagon")
 w._column(at+Vector3.UP*8.95,4.35,.54,"harbor_trim",false,"octagon")
 w._include("tapered",at+Vector3.UP*10.65,Vector3(3.4,3.15,3.4),"harbor_body")
 for side in [-1,1]:
  w._beam(at+Vector3(side*2.05,.8,0),at+Vector3(side*1.17,6.6,0),.54,"harbor_trim","octagon")
  for i in range(4):
   w._box(at+Vector3(side*1.16,2.2+i*1.25,1.39),Vector3(.48,.67,.12),"inset")
   w._box(at+Vector3(side*1.16,2.2+i*1.25,1.47),Vector3(.13,.46,.07),"signal_green")
 for i in range(8):
  var theta:=i*TAU/8.0
  var d:=Vector3(cos(theta),0,sin(theta))
  w._beam(at+Vector3.UP*8.65+d*1.65,at+Vector3.UP*10.75+d*1.15,.14,"harbor_trim")
 w._label("PUMP "+str(serial),at+Vector3(0,3.6,1.67),.35,"symbol")

static func _crane(w:Node,at:Vector3,yaw:float)->void:
 # A real tall articulated truss silhouette (decorative machinery, blocked footing).
 var basis:=Basis(Vector3.UP,yaw)
 w._box(at+Vector3.UP*.72,Vector3(3.6,1.44,4.1),"harbor_edge",true)
 for side in [-1,1]:
  var a:=at+basis*Vector3(side*1.15,.5,0)
  var b:=a+Vector3.UP*12
  w._beam(a,b,.40,"harbor_trim","octagon")
  for i in range(4):
   var low:=at+basis*Vector3(-1.15,1.3+i*2.7,0);var high:=at+basis*Vector3(1.15,3.9+i*2.7,0)
   w._beam(low,high,.14,"harbor_edge")
 var top:=at+Vector3.UP*12
 var tip:=top+basis*Vector3(0,-1.3,-12)
 var counter:=top+basis*Vector3(0,-.45,5.8)
 w._beam(counter,tip,.52,"harbor_trim","octagon")
 w._beam(top+Vector3.UP*2.4,tip,.18,"harbor_edge")
 for i in range(5):
  var p:=top.lerp(tip,float(i)/5.0)
  var q:=top.lerp(tip,float(i+1)/5.0)
  w._beam(p+Vector3.UP*1.1,q,.11,"harbor_trim")
 w._box(counter+Vector3.DOWN*.9,Vector3(2.25,1.7,2.4),"harbor_body")
 w._beam(tip,tip+Vector3.DOWN*4.9,.065,"dark")
 w._include("ring",tip+Vector3.DOWN*5.05,Vector3(.8,.8,.8),"harbor_trim",Vector3(PI*.5,yaw,0))

static func _warehouse(w:Node,at:Vector3,variant:int)->void:
 # Low wide dock workshops contrasted with the pump towers and high cranes.
 var height:=5.2 if variant%2==0 else 6.5
 w._box(at+Vector3.UP*height*.5,Vector3(9.4,height,7.3),"harbor_body",true)
 w._box(at+Vector3.UP*(height+.15),Vector3(10.0,.32,8.0),"harbor_trim")
 for side in [-1,1]:
  var x:float=float(side)*4.7
  for i in range(3):
   w._box(at+Vector3(x,1.05+i*1.35,0),Vector3(.13,.16,7.0),"harbor_trim")
 w._box(at+Vector3(0,1.75,3.72),Vector3(3.8,3.25,.17),"inset")
 for i in range(5):
  w._box(at+Vector3(0,.55+i*.57,3.86),Vector3(3.65,.11,.15),"harbor_edge")
 for side in [-1,1]:
  w._box(at+Vector3(side*3.2,height*.67,3.72),Vector3(1.8,.7,.15),"windowdark")
  w._box(at+Vector3(side*3.2,height*.67,3.82),Vector3(1.45,.21,.04),"signal_green")
 w._label("DRY DOCK  "+str(variant+1),at+Vector3(0,height+.58,3.7),.43,"symbol")

static func _sanctuary(w:Node)->void:
 var center:=Vector3(0,.15,-47)
 # Immense intact tide gate at the southern edge. The boss court is open;
 # the circular portal/sluice is a monumental background, not a prop wall.
 for side in [-1,1]:
  var at:=center+Vector3(side*11.5,0,0)
  w._box(at+Vector3.UP*4.4,Vector3(5.5,8.8,4.4),"harbor_body",true)
  w._column(at+Vector3.UP*9.4,6.2,1.8,"harbor_trim",false,"octagon")
  for i in range(4):
   w._box(at+Vector3(0,1.6+i*1.65,2.28),Vector3(3.6,.24,.16),"harbor_trim")
  w._beam(at+Vector3(0,8.8,0),center+Vector3(side*4.8,13.9,0),.84,"harbor_edge")
 w._include("thin_ring",center+Vector3.UP*9.4,Vector3(17.5,17.5,17.5),"harbor_trim",Vector3(PI*.5,0,0))
 w._include("ring",center+Vector3.UP*9.4,Vector3(15.8,15.8,15.8),"harbor_body",Vector3(PI*.5,0,0))
 for i in range(16):
  var a:=i*TAU/16.0
  var p:=center+Vector3(8.7*cos(a),9.4+8.7*sin(a),.16)
  w._box(p,Vector3(.18,.73,.28),"signal_green",false,Vector3(0,0,-a))
 for i in range(11):
  var x:=-14.0+i*2.8
  w._box(center+Vector3(x,.08,4.0),Vector3(.05,.06,5.2),"harbor_trim")
 w._label("TIDE LEDGER // 07",center+Vector3(0,4.8,2.0),.59,"symbol")

static func _mark_lanes(w:Node)->void:
 # Each terrace has a different pattern. Two clearly marked reconstruction
 # approaches, no fake road continuing over the missing deck.
 for spec:Dictionary in SOCKETS:
  if spec.type!="span":continue
  var at:Vector3=spec.socket
  for side in [-1,1]:
   w._box(at+Vector3(side*2.7,.024,1.8),Vector3(.1,.048,4.8),"symbol")
   w._column(at+Vector3(side*3.65,1.12,.20),.76,2.2,"harbor_trim",true,"octagon")
   w._box(at+Vector3(side*3.65,1.48,.62),Vector3(.23,.59,.08),"signal_green")
  for i in range(5):
   var p:=at+Vector3(0,.035,2.1+i*.64)
   w._beam(p+Vector3(-.75,0,.24),p,.055,"signal_green")
   w._beam(p,p+Vector3(.75,0,.24),.055,"signal_green")
  # Physical pillar-mounted plaque, not a huge floating overlay in FPP.
  var plate:=at+Vector3(-3.65,2.23,.64)
  w._box(plate,Vector3(1.68,.39,.09),"harbor_edge")
  w._label("FORGE  01" if spec.id=="span_a" else "FORGE  02",plate+Vector3(0,0,.06),.15,"symbol")

static func populate(w:Node)->Dictionary:
 _atmosphere(w)
 _deck(w,22,54.0);_deck(w,-10,14);_deck(w,-54,-18);_deck_finish(w)
 _gap_rail(w,22.10,-17);_gap_rail(w,13.90,-17);_gap_rail(w,-9.90,20);_gap_rail(w,-18.10,20)
 # Ends are physically bounded by quay walls and decorative structure.
 for edge in [-53.5,53.5]:w._box(Vector3(0,.95,edge),Vector3(114,1.6,.7),"harbor_edge",true)
 for side in [-1,1]:
  _tide_pylon(w,Vector3(side*46,.15,31),1 if side<0 else 2)
  _tide_pylon(w,Vector3(side*46,.15,-25),3 if side<0 else 4)
  _warehouse(w,Vector3(side*34,.15,43),1 if side<0 else 2)
  _warehouse(w,Vector3(side*37,.15,2),3 if side<0 else 4)
  _crane(w,Vector3(side*48,.15,-1),side*.8)
  # Far coast silhouettes on piles, deliberately outside walkable bounds.
  for j in range(6):
   var at:=Vector3(side*(68+j%2*9),-.9,42-j*17)
   w._box(at+Vector3.UP*3.4,Vector3(8.5,7.1,11.2),"harbor_edge")
   w._column(at+Vector3.UP*8.5,4.9,6.6,"harbor_body",false,"octagon")
 _sanctuary(w);_mark_lanes(w)
 for i in range(12):
  var p:Vector3=[Vector3(-44,.15,45),Vector3(45,.15,43),Vector3(-40,.15,29),Vector3(37,.15,27),Vector3(-44,.15,6),Vector3(46,.15,9),Vector3(-36,.15,-7),Vector3(43,.15,-7),Vector3(-41,.15,-22),Vector3(43,.15,-24),Vector3(-36,.15,-43),Vector3(37,.15,-45)][i]
  w._cache(p,i,6)
 w._counts["bridged_channels"]=2
 return {"spawn":Vector3(0,.30,44),"objective_positions":OBJ.duplicate(),"enemy_positions":ENEMIES.duplicate(),"bounds":BOUNDS,"sector_name":"Folded Harbor","sector_code":"FH–07","landmark":"Tide Ledger","landmarks":["Drowned Quay","Pump Terrace","Lattice Crossing","Tide Ledger"],"forge_sockets":SOCKETS.duplicate(true)}
