extends RefCounted
## Cinder Gyre: three physical dry decks divided by two genuine trench gaps.
## Visible barriers correspond to static shapes; only InertiaSystem can
## provide aligned movable deck support. All authored art is original.
const BOUNDS:=Rect2(-66,-58,132,116)
const OBJ:Array[Vector3]=[Vector3(-4.25,.15,18.2),Vector3(4.25,.15,-12.8),Vector3(0,.15,-31.6),Vector3(-18,.15,-42),Vector3(0,.15,-51)]
const ENEMIES:Array[Vector3]=[Vector3(-14,.15,31),Vector3(16,.15,27),Vector3(-19,.15,-8),Vector3(18,.15,-4),Vector3(-22,.15,-40),Vector3(0,.15,-44)]
const DECKS=[{"near":56.0,"far":16.0},{"near":4.0,"far":-15.0},{"near":-30.0,"far":-56.0}]

static func atmosphere(w:Node)->void:
 var env:=Environment.new();env.background_mode=Environment.BG_SKY
 var sky:=Sky.new();var sm:=ProceduralSkyMaterial.new()
 sm.sky_top_color=Color("#252333");sm.sky_horizon_color=Color("#765044");sm.ground_bottom_color=Color("#222b2d");sm.ground_horizon_color=Color("#493639");sm.sun_angle_max=0
 sky.sky_material=sm;env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#b4c7c1");env.ambient_light_energy=.32
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.fog_enabled=true;env.fog_density=.0058;env.fog_light_color=Color("#53434a");env.fog_sky_affect=.15
 w._sector_environment=env;w._closed_sky=sky
 var atmosphere:=WorldEnvironment.new();atmosphere.name="CinderHeat";atmosphere.environment=env;w._generated.add_child(atmosphere)
 var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-38,42,0);key.light_color=Color("#f7dbbc");key.light_energy=.78;key.shadow_enabled=true;key.directional_shadow_max_distance=64;key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS;w._generated.add_child(key)

static func _deck(w:Node,near:float,far:float,serial:int)->void:
 var center:=(near+far)*.5;var length:=near-far
 # The visible floor has a shared opaque tiled finish, including mobile.
 # Preserve the exact original support collider; the top surface stays Y=0.
 w._box_collision(Vector3(0,-.30,center),Vector3(128,.6,length))
 w._box(Vector3(0,-.32,center),Vector3(128,.58,length),"cinder_char")
 # Native metre-scaled UVs: one inexpensive opaque material instead of
 # world-space triplanar sampling on every mobile floor pixel.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var h:=length*.5
 for v:Vector3 in [Vector3(-64,0,-h),Vector3(64,0,-h),Vector3(64,0,h),Vector3(-64,0,-h),Vector3(64,0,h),Vector3(-64,0,h)]:
  st.set_normal(Vector3.UP);st.set_uv(Vector2((v.x+64)*.55,(v.z+h)*.55));st.add_vertex(v)
 st.generate_tangents()
 var floor_mesh:=st.commit()
 var floor_node:=MeshInstance3D.new();floor_node.name="CinderDryDeck_"+str(serial);floor_node.mesh=floor_mesh
 if w._cinder_floor_material==null:
  var mat:=StandardMaterial3D.new();mat.resource_name="CinderSharedOpaqueDeck";mat.albedo_color=Color("#68706a");mat.roughness=.82;mat.metallic=.14
  mat.texture_repeat=true;mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  w._cinder_floor_material=mat;apply_floor_profile(w,w.graphics_profile)
 floor_node.material_override=w._cinder_floor_material;w._visuals.add_child(floor_node);floor_node.position=Vector3(0,0,center)
 # Long load strips give the central route physical meaning without adding obstacles.
 for side in [-1,1]:
  w._box(Vector3(side*3.2,.014,center),Vector3(.14,.025,length-.5),"cinder_gold")
  w._box(Vector3(side*6.1,.012,center),Vector3(.10,.018,length-.5),"secondary")
  for k in range(4):
   var z:=lerpf(far+1.6,near-1.6,float(k)/3.0)
   w._box(Vector3(side*4.7,.018,z),Vector3(2.55,.028,.10),"cinder_gold")
 # Different outer floor courts with inlaid brown ceramic slabs.
 for side in [-1,1]:
  for x in [18.0,31.0,44.0]:
   w._box(Vector3(side*x,.014,center),Vector3(8.8,.026,length-.7),"cinder_char")
   for j in range(2):
    w._box(Vector3(side*x,.030,center+(j-.5)*length*.52),Vector3(7.8,.018,.1),"trim")
 w._counts["cinder_deck_"+str(serial)]=1

static func apply_floor_profile(w:Node,profile:String)->void:
 var m:StandardMaterial3D=w._cinder_floor_material
 if m==null:return
 var low:=profile=="performance";var quality:=profile=="quality"
 m.albedo_texture=load("res://assets/environment/finishes/cinder_gyre_mobile.png" if low else "res://assets/environment/finishes/cinder_gyre_albedo.png")
 m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
 m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if low else BaseMaterial3D.SPECULAR_SCHLICK_GGX
 m.normal_enabled=quality;m.normal_texture=load("res://assets/environment/finishes/cinder_gyre_normal.png") if quality else null;m.normal_scale=.34
 m.roughness_texture=load("res://assets/environment/finishes/cinder_gyre_rough.png") if quality else null
 m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
 apply_machine_profile(w,profile)

static func apply_machine_profile(w:Node,profile:String)->void:
 var m:StandardMaterial3D=w._cinder_machine_material
 if m==null:return
 var low:=profile=="performance";var quality:=profile=="quality"
 m.albedo_texture=load("res://assets/environment/finishes/cinder_machine_mobile.png" if low else "res://assets/environment/finishes/cinder_machine_albedo.png")
 m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
 m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if low else BaseMaterial3D.SPECULAR_SCHLICK_GGX
 m.normal_enabled=quality;m.normal_texture=load("res://assets/environment/finishes/cinder_machine_normal.png") if quality else null;m.normal_scale=.50

static func _machine_quad(st:SurfaceTool,center:Vector3,size:Vector2,region:Rect2)->void:
 # Front-facing +Z, Godot clockwise winding; the atlas uses top-left UV.
 var u0:=region.position.x/1024.0;var u1:=region.end.x/1024.0
 var v0:=region.position.y/1024.0;var v1:=region.end.y/1024.0
 var x:=size.x*.5;var y:=size.y*.5
 var points:=[Vector3(-x,-y,0),Vector3(-x,y,0),Vector3(x,y,0),Vector3(-x,-y,0),Vector3(x,y,0),Vector3(x,-y,0)]
 var uv:=[Vector2(u0,v1),Vector2(u0,v0),Vector2(u1,v0),Vector2(u0,v1),Vector2(u1,v0),Vector2(u1,v1)]
 for i in range(6):
  st.set_normal(Vector3(0,0,1));st.set_uv(uv[i]);st.add_vertex(center+points[i])

static func _machine_faces(w:Node)->void:
 # Six turbine faces and one unique furnace, atlas-bound, opaque, no physics.
 # Replaces 39 visual bars/diagonals, does not add gameplay collision.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for serial in range(2,8):
  var side:float=-1 if serial%2==0 else 1
  var z:float=[36.0,36.0,22.6,22.6,-5.0,-5.0,-38.5,-38.5][serial]
  var region:=Rect2(16+512*(serial%2),528,479,479)
  _machine_quad(st,Vector3(side*39,6.8,z+4.045),Vector2(4.45,5.00),region)
 # The wide furnace panel sits just before the wall, behind physical columns.
 _machine_quad(st,Vector3(0,7.4,-53.06),Vector2(18.8,13.95),Rect2(16,16,991,474))
 st.generate_tangents()
 var node:=MeshInstance3D.new();node.name="CinderMachineFaces";node.mesh=st.commit()
 var m:=StandardMaterial3D.new();m.resource_name="CinderOpaqueMachineAtlas";m.albedo_color=Color.WHITE;m.roughness=.77;m.metallic=.09
 m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;m.texture_repeat=false
 w._cinder_machine_material=m;apply_machine_profile(w,w.graphics_profile)
 node.material_override=m;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;w._visuals.add_child(node)

static func _edge(w:Node,z:float,direction:float)->void:
 # Real handrails are offset onto the dry deck; they do not intersect the
 # lateral moving deck's service envelope. Central aperture remains 5.6m.
 for side in [-1,1]:
  w._box(Vector3(side*33.35,.56,z+direction*.32),Vector3(61.1,1.12,.28),"cinder_char",true)
  w._box(Vector3(side*33.35,1.16,z+direction*.32),Vector3(61.1,.15,.36),"cinder_gold")
  for x in [4.5,11.5,19.5,27.5,35.5,43.5,51.5,59.5]:
   w._box(Vector3(side*x,.62,z+direction*.32),Vector3(.28,1.35,.44),"trim")
  w._box(Vector3(side*3.05,.70,z+direction*.48),Vector3(.42,1.4,.52),"cinder_gold",true)
  w._box(Vector3(side*2.82,.036,z+direction*.9),Vector3(.14,.04,1.46),"warm")
 # Distinct amber warning chevrons immediately before the crossing.
 for i in range(3):
  var x:float=-1.75+i*1.75
  w._box(Vector3(x,.032,z+direction*.70),Vector3(.33,.04,.68),"cinder_gold",false,Vector3(0,PI*.25,0))

static func _outer_shell(w:Node)->void:
 for side in [-1,1]:
  var x:float=side*64.6
  w._box(Vector3(x,3.1,0),Vector3(1.4,11.0,116),"cinder_char",true)
  for z in range(-49,50,14):
   w._box(Vector3(x-side*1.0,6.5,z),Vector3(1.4,13.0,9.8),"cinder_steel")
   w._box(Vector3(x-side*1.78,6.5,z),Vector3(.12,9.2,.42),"cinder_gold")
  for j in range(4):
   var z:float=-43.0+28*j
   var h:float=14.0+float((j+1)%3)*3.6
   w._box(Vector3(side*67.2,h*.5,z),Vector3(5.0,h,18.5),"cinder_char")
   w._box(Vector3(side*66.0,h*.7,z),Vector3(3.3,.64,15.5),"cinder_brass")
 for side in [-1,1]:
  w._box(Vector3(0,3.2,side*56.5),Vector3(130,8.2,1.4),"cinder_char",true)
 # Giant turbines hang above the court, each rib is a separate visual piece
 # but shares the same two opaque materials. No inaccessible hidden collision.
 for z in [38.0,0.0,-43.0]:
  var prior:=Vector3(-64,13,z)
  for k in range(1,13):
   var t:=k/12.0;var next:=Vector3(lerpf(-64,64,t),13+17*sin(t*PI),z)
   w._beam(prior,next,1.8,"cinder_steel","cube",2.3)
   if k%2==0:w._beam(prior+Vector3(0,-.72,1.12),next+Vector3(0,-.72,1.12),.22,"cinder_gold","cube",.18)
   prior=next

static func _turbine(w:Node,base:Vector3,serial:int)->void:
 # Stepped industrial tower with an off-axis intake, not another circular gate.
 w._column(base+Vector3.UP*.65,10.3,1.3,"cinder_char",true,"octagon")
 w._column(base+Vector3.UP*7.1,7.8,11.6,"cinder_steel",true,"octagon")
 w._column(base+Vector3.UP*13.1,10.2,.75,"trim",false,"octagon")
 w._column(base+Vector3.UP*15.4,6.4,3.8,"cinder_brass",false,"tapered")
 for side in [-1,1]:
  w._beam(base+Vector3(side*4.1,1.15,-3.1),base+Vector3(side*2.65,12.0,-2.6),.72,"cinder_brass","cube",.62)
  w._beam(base+Vector3(side*4.1,1.15,3.1),base+Vector3(side*2.65,12.0,2.6),.72,"cinder_brass","cube",.62)
 w._box(base+Vector3(0,6.8,3.91),Vector3(4.6,5.12,.22),"cinder_char")
 if serial in [1,2]:
  # The arrival pair is a distinct rotating heat exchanger, not a copy
  # of the sealed portals elsewhere. It sits on the same existing tower.
  w._ring(base+Vector3(0,6.8,4.10),4.15,"cinder_brass")
  w._ring(base+Vector3(0,6.8,4.28),3.70,"cinder_steel")
  w._animated_fan(base+Vector3(0,6.8,4.43),3.25,.46,"cinder_gold")
  w._box(base+Vector3(0,4.45,4.12),Vector3(1.9,.18,.18),"cool")

 w._label("GYRE / %02d"%serial,base+Vector3(0,9.5,4.02),.39,"symbol")

static func _furnace(w:Node)->void:
 # The final landmark is a multi-tiered radial ash furnace in front of
 # a massive rectangular heat exchange wall; clear central combat court.
 w._box(Vector3(0,7.4,-54.2),Vector3(30.8,14.8,2.1),"cinder_char",true)
 for side in [-1,1]:
  var x:float=side*12.3
  w._column(Vector3(x,7.1,-51.6),5.4,14.2,"cinder_steel",true,"octagon")
  w._column(Vector3(x,14.3,-51.6),7.2,.62,"cinder_brass",false,"octagon")
  w._beam(Vector3(x,14.6,-51.6),Vector3(side*5.8,17.2,-53),.85,"cinder_gold")
  w._box(Vector3(x,7,-48.85),Vector3(1.05,9.2,.20),"warm")
 w._label("CONSERVATION ENGINE",Vector3(0,10.0,-52.46),.73,"symbol")

static func populate(w:Node)->Dictionary:
 atmosphere(w);_outer_shell(w)
 for i in range(DECKS.size()):
  var row:Dictionary=DECKS[i];_deck(w,row.near,row.far,i+1)
 for zdir in [[16.0,1.0],[4.0,-1.0],[-15.0,1.0],[-30.0,-1.0]]:_edge(w,float(zdir[0]),float(zdir[1]))
 # The actual open gap has an opaque dark coolant basin below, no walkable
 # floor in either trench. Falling is distinct from traversing a moving deck.
 for region in [[16.0,4.0],[-15.0,-30.0]]:
  var center:float=(region[0]+region[1])*.5;var length:float=region[0]-region[1]
  w._box(Vector3(0,-3.5,center),Vector3(128,.24,length),"cinder_coolant")
  for side in [-1,1]:
   w._box(Vector3(side*58.0,-2.4,center),Vector3(4.2,2.2,length),"cinder_steel")
 for serial in range(8):
  var side:float=-1 if serial%2==0 else 1
  var z:float=[36.0,36.0,22.6,22.6,-5.0,-5.0,-38.5,-38.5][serial]
  _turbine(w,Vector3(side*39,0,z),serial+1)
 _furnace(w);_machine_faces(w)
 for i in range(12):
  var p:Vector3=[Vector3(-18,.15,44),Vector3(18,.15,44),Vector3(-24,.15,29),Vector3(24,.15,29),Vector3(-16,.15,20),Vector3(16,.15,20),Vector3(-26,.15,-5),Vector3(26,.15,-5),Vector3(-18,.15,-36),Vector3(18,.15,-36),Vector3(-31,.15,-47),Vector3(31,.15,-47)][i]
  w._cache(p,i,8)
 w._counts["cinder_trenches"]=2
 return {"spawn":Vector3(0,.15,49),"objective_positions":OBJ.duplicate(),"echo_position":Vector3(-20,.15,-45),"enemy_positions":ENEMIES.duplicate(),"bounds":BOUNDS,"sector_name":"Cinder Gyre","sector_code":"CG–09","landmark":"Conservation Engine","landmarks":["Ash Arrival","Intake Deck","Return Deck","Conservation Engine"]}
