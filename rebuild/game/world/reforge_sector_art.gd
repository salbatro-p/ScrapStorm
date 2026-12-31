extends RefCounted
## Non-gameplay, skyline-scale architecture. No new paths, triggers or collision.
const STEMS := ["iron_city","rust_desert","frost_garden","pressure_deep","edge_of_ship","echolight","folded_harbor","meridian_vault","cinder_gyre","iteration_foundry","orison_array"]
const IDENTITIES := ["Crane rail skyline","Rift strata / dragline","Glacial conservatory","Circular pressure bulkheads","Orbital tether / sail","Impact crystal forest","Shipbreaker's ribs","Optical aperture","Thermal exhaust crown","Mechanical assembly cradle","Signal listening array"]
const DIR := "res://assets/environment/reforge_hdr/"

class Assembly:
	var surface := SurfaceTool.new()
	var signal_surface := SurfaceTool.new()
	var triangles := 0
	var signal_triangles := 0
	var box_mesh := BoxMesh.new()
	var cylinder_mesh := CylinderMesh.new()
	var wedge_mesh := CylinderMesh.new()
	func _init()->void:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		signal_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		cylinder_mesh.radial_segments=12;cylinder_mesh.rings=0;cylinder_mesh.height=1.0
		wedge_mesh.radial_segments=6;wedge_mesh.rings=0;wedge_mesh.height=1.0;wedge_mesh.top_radius=.13;wedge_mesh.bottom_radius=.5
	func add(mesh:Mesh, xf:Transform3D, col:Color, glow:=false)->void:
		var src:=mesh.surface_get_arrays(0)
		var vs:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
		var ns:PackedVector3Array=src[Mesh.ARRAY_NORMAL]
		var uv:PackedVector2Array=src[Mesh.ARRAY_TEX_UV]
		var ix:PackedInt32Array=src[Mesh.ARRAY_INDEX]
		var normal_basis:=xf.basis.inverse().transposed()
		var st:=signal_surface if glow else surface
		var count:=ix.size() if not ix.is_empty() else vs.size()
		for j in count:
			var i:=ix[j] if not ix.is_empty() else j
			st.set_color(col)
			st.set_normal((normal_basis*ns[i]).normalized())
			st.set_uv(uv[i])
			st.add_vertex(xf*vs[i])
		if glow:signal_triangles+=count/3
		else:triangles+=count/3
	func box(p:Vector3,d:Vector3,col:Color,rotation:=Vector3.ZERO,glow:=false)->void:
		add(box_mesh,Transform3D(Basis.from_euler(rotation).scaled_local(d),p),col,glow)
	func beam(a:Vector3,b:Vector3,width:float,depth:float,col:Color,glow:=false)->void:
		var v:=b-a
		var y:=v.normalized()
		var guide:=Vector3.FORWARD if absf(y.dot(Vector3.FORWARD))<.96 else Vector3.RIGHT
		var x:=y.cross(guide).normalized()
		var z:=x.cross(y).normalized()
		add(box_mesh,Transform3D(Basis(x*width,y*v.length(),z*depth),(a+b)*.5),col,glow)
	func pillar(p:Vector3,d:Vector3,col:Color,rotation:=Vector3.ZERO,pointed:=false)->void:
		add(wedge_mesh if pointed else cylinder_mesh,Transform3D(Basis.from_euler(rotation).scaled_local(d),p),col)
	func arch(z:float,span:float,height:float,base:float,col:Color,width:float,depth:float,n:=12)->void:
		var prev:=Vector3(-span,base,z)
		for i in range(1,n+1):
			var a:=PI*float(i)/n
			var next:=Vector3(-span*cos(a),base+height*sin(a),z)
			beam(prev,next,width,depth,col);prev=next
	func finish(root:Node3D,low:bool,stem:String)->void:
		for i in 2:
			var st:=surface if i==0 else signal_surface
			if (triangles if i==0 else signal_triangles)==0:continue
			st.index()
			st.generate_tangents()
			var instance:=MeshInstance3D.new();instance.name="StructuralSilhouette" if i==0 else "SignalInlays"
			instance.mesh=st.commit()
			var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.roughness=.72
			if i==0:
				mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
				mat.metallic=.14
				mat.albedo_texture=load("res://assets/environment/reforge_surfaces/"+stem+".png")
				if not low:
					mat.normal_enabled=true
					mat.normal_texture=load("res://assets/environment/reforge_surfaces/"+stem+"_normal.png")
					mat.normal_scale=.55
			else:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			instance.material_override=mat;instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(instance)

static func install(world:Node3D,index:int)->void:
	var a:=Assembly.new()
	var root:=Node3D.new();root.name="ReforgeArchitecture";root.set_meta("identity",IDENTITIES[index]);root.set_meta("sector",index);root.set_meta("non_gameplay",true)
	world._generated.add_child(root)
	match index:
		0: # Iron: working crane rails and suspended hoist over the original roof story.
			for x in [-21.0,21.0]:
				a.box(Vector3(x,12,-11),Vector3(2.6,4,54), Color("#344352"))
				a.box(Vector3(x,14,-11),Vector3(.55,.3,55), Color("#a28351"))
				for z in [-34.,-8.,17.]:
					a.beam(Vector3(x,10,z),Vector3(signf(x)*38,16,z),1.9,1.5,Color("#273845"))
			for z in [-13.,17.]:
				a.beam(Vector3(-23,14,z),Vector3(23,14,z),1.8,2.1,Color("#715c42"))
				for x in [-15.,0.,15.]:a.beam(Vector3(x-5,14,z),Vector3(x+5,17,z),.55,.65,Color("#ad945c"))
			a.box(Vector3(-12,11.2,-13),Vector3(4.5,3.2,3.8),Color("#a17844"))
			a.box(Vector3(-12,9.35,-13),Vector3(2.7,.22,2.9),Color("#67cbd2"),Vector3.ZERO,true)
		1: # Rust: irregular quarried strata, exposed dragline above the hull.
			for side in [-1.,1.]:
				for i in 9:
					var z:float=-52+12*i
					var h:float=16+13*absf(sin(i*1.83+side))
					var x:float=side*(44+2.8*cos(i*2.1))
					for step in 3:
						a.pillar(Vector3(x,4+h*(step+.5)/3,z+1.7*sin(i+step)),Vector3(19-step*3,h/3+1,15-step*2),Color("#89694f").darkened(step*.16),Vector3(0,i*.7,side*.05),true)
			a.beam(Vector3(-26,8,-43),Vector3(-16,28,-42),2.1,3.6,Color("#3c332e"))
			a.beam(Vector3(-16,28,-42),Vector3(24,21,-45),1.8,2.5,Color("#b08243"))
			for x in [-12.,-4.,4.,12.,20.]:
				a.beam(Vector3(x-4,27,-42),Vector3(x+3,21,-44),.4,.6,Color("#675137"))
		2: # Frost: vaulted greenhouse arches; ice branches grow above the wall.
			for z in [-31.,-12.,7.,26.]:
				a.arch(z,38.0,20.0,7.0,Color("#688797"),1.3,1.7,16)
				a.arch(z+.15,37.3,19.2,7.0,Color("#a9eaf0"),.18,.22,16)
				a.beam(Vector3(-38,7,z),Vector3(-38,2,z),2,2,Color("#65818a"))
				a.beam(Vector3(38,7,z),Vector3(38,2,z),2,2,Color("#65818a"))
			for i in 9:
				var side:= -1.0 if i%2==0 else 1.0
				var p:=Vector3(side*43,13,-38+i*9)
				a.pillar(p,Vector3(4.4,19+2*(i%3),3.1),Color("#87b2c7"),Vector3(.17,.6*i,-side*.26),true)
				a.pillar(p+Vector3(-side*4,5,2),Vector3(2.3,11,2.8),Color("#d1eef4"),Vector3(.3,0,-side*.46),true)
		3: # Deep: pressure-vessel cross-sections rather than a rectangular ship ceiling.
			for z in [-30.,-10.,10.,30.]:
				a.arch(z,37.0,20.0,5.6,Color("#243c43"),3.5,3.2,16)
				a.arch(z+.8,34.8,18.8,5.7,Color("#92694d"),.9,.65,16)
				for side in [-1.,1.]:
					a.box(Vector3(side*35,7.2,z),Vector3(4.5,13,4),Color("#28434a"))
					a.box(Vector3(side*32.3,10.4,z),Vector3(.27,6.9,.5),Color("#e29662"),Vector3.ZERO,true)
			for x in [-10.,10.]:
				a.beam(Vector3(x,24,-40),Vector3(x,24,40),2.4,2.4,Color("#385560"))
		4: # Edge: distinct off-deck radiator sails and a tether gantry.
			for x in [-51.,52.]:
				a.pillar(Vector3(x,10,-38),Vector3(5,31,5),Color("#3b5767"))
				for j in 5:
					a.box(Vector3(x,8+j*4,-47),Vector3(14,.38,11),Color("#547589"),Vector3(.28,0,.24*signf(x)))
					a.box(Vector3(x,8+j*4+.25,-47),Vector3(13.6,.12,10.4),Color("#1c344b"),Vector3(.28,0,.24*signf(x)))
			# V84: the old crossbeam obstructed the new orbital collar and planet.
			# Radiator masts remain as separate skyline structures.
		5: # Echolight: asymmetric impact forest.
			for i in 11:
				var side:= -1.0 if i<6 else 1.0;var z:float=-55+float(i%6)*23
				var x:=side*(60+5*sin(i))
				a.pillar(Vector3(x,12+5*absf(sin(i*2.4)),z),Vector3(7+2*sin(i),29+8*cos(i*.8),6),Color("#43535e"),Vector3(.15*sin(i),i*.52,-side*.19),true)
				a.pillar(Vector3(x-side*5,10,z+3),Vector3(2.5,17,3),Color("#a6d5c1"),Vector3(-.18,i,-side*.38),true)
		6: # Harbor: ribs from the wrecked hull, physically separated from forge paths.
			for z in [-52.,-33.,29.,49.]:
				for side in [-1.,1.]:
					var x:float=side*59
					a.beam(Vector3(x,1,z),Vector3(side*51,16,z),3.6,4.2,Color("#3d484e"))
					a.beam(Vector3(side*51,16,z),Vector3(side*36,25,z),3.0,3.5,Color("#7c6149"))
					a.beam(Vector3(side*51,16,z+.3),Vector3(side*36,25,z+.3),.32,.3,Color("#c3a47a"),true)
			for x in [-52.,52.]:a.beam(Vector3(x,16,-58),Vector3(x,16,58),4.2,2.3,Color("#35454c"))
		7: # Meridian: external iris aperture, not the interactive prism mechanism.
			for side in [-1.,1.]:
				a.pillar(Vector3(side*39,11,-56),Vector3(11,28,10),Color("#a5a6a0"),Vector3(0,.39,side*.18))
				a.beam(Vector3(side*39,20,-56),Vector3(side*16,31,-57),4.,5.,Color("#879993"))
			for j in 12:
				var an:=TAU*j/12.0;var bn:=TAU*(j+1)/12.0
				a.beam(Vector3(cos(an)*15,25+sin(an)*15,-60),Vector3(cos(bn)*15,25+sin(bn)*15,-60),2.7,3.4,Color("#b2b6ae"))
				a.beam(Vector3(cos(an)*12,25+sin(an)*12,-59),Vector3(cos(bn)*12,25+sin(bn)*12,-59),.4,.4,Color("#91d2c7"),true)
		8: # Cinder: thermal heat-exchanger crowns outside the crossings.
			for side in [-1.,1.]:
				for i in 5:
					var z:float=-48+i*24
					var p:=Vector3(side*65,13+2*(i%2),z)
					a.pillar(p,Vector3(6.3,31,6.3),Color("#493a34"))
					a.pillar(p+Vector3(0,14.5,0),Vector3(9.1,3.5,9.1),Color("#8b6148"))
					for j in 3:a.box(p+Vector3(-side*4,3.5+j*5,0),Vector3(.5,.9,4.6),Color("#b99662"))
				a.beam(Vector3(side*64,23,-54),Vector3(side*64,23,54),2.9,2.9,Color("#895b3e"))
		9: # Foundry: mechanical cradle rails, anchored beyond the playable boundary.
			for side in [-1.,1.]:
				for z in [-53.,45.]:
					a.beam(Vector3(side*74,2,z),Vector3(side*60,25,z),5,5,Color("#3a454b"))
					a.beam(Vector3(side*60,25,z),Vector3(side*33,33,z),3.8,4,Color("#7f8990"))
					a.pillar(Vector3(side*60,25,z),Vector3(10,4,10),Color("#a69169"),Vector3(PI*.5,0,0))
				a.beam(Vector3(side*60,24,-54),Vector3(side*60,24,46),3.8,4,Color("#5e666c"))
		10: # Orison: aerial receiver branches + acoustic-wave truss.
			for z in [-18.,7.,28.]:
				a.beam(Vector3(-13,5,z),Vector3(-7,11,z),1.1,1.5,Color("#5e697a"))
				a.beam(Vector3(13,5,z),Vector3(7,11,z),1.1,1.5,Color("#5e697a"))
				a.beam(Vector3(-7,11,z),Vector3(7,11,z),.9,1.1,Color("#a59e83"))
				for x in [-5.,0.,5.]:a.box(Vector3(x,10.3,z),Vector3(.18,.3,2.7),Color("#a9d1df"),Vector3.ZERO,true)
	a.finish(root,world.graphics_profile=="performance",STEMS[index])
	root.set_meta("triangles",a.triangles+a.signal_triangles)
	world._counts["reforge_triangles"]=a.triangles+a.signal_triangles
	world._counts["reforge_draws"]=root.get_child_count()
	world._counts["reforge_identity"]=IDENTITIES[index]
	# Use authored scene-linear radiance; keep existing light sources and physics.
	if world._sector_environment:
		var env:Environment=world._sector_environment
		var opened:Sky=null
		if index==0 and world._closed_sky and env.sky!=world._closed_sky:
			opened=env.sky
			env.sky=world._closed_sky
		if not env.sky:env.sky=Sky.new()
		env.background_mode=Environment.BG_SKY
		env.fog_sky_affect=.12 if index==3 else .035
		world._closed_fog_sky_affect=env.fog_sky_affect
		world._closed_sky=env.sky
		apply_profile(world,world.graphics_profile)
		if opened:env.sky=opened

static func apply_profile(world:Node3D,profile:String)->void:
	if not is_instance_valid(world._sector_environment):return
	var env:Environment=world._sector_environment
	# Change the cached closed HDR's profile when an open roof is active,
	# while leaving the active story-dependent orbit sky object untouched.
	if not env.sky:env.sky=Sky.new()
	var target_sky:Sky=world._closed_sky if world._sector==0 and world._closed_sky else env.sky
	var pan:=target_sky.sky_material as PanoramaSkyMaterial
	if not pan:pan=PanoramaSkyMaterial.new();target_sky.sky_material=pan
	var path:String=DIR+STEMS[world._sector]+("_performance" if profile=="performance" else "")+".hdr"
	if not ResourceLoader.exists(path):path=DIR+STEMS[world._sector]+".hdr"
	if ResourceLoader.exists(path):
		var texture:=load(path) as Texture2D
		if texture:pan.panorama=texture
	pan.energy_multiplier=[1.25,1.35,1.2,1.0,1.0,1.12,1.35,1.18,.8,1.15,1.15][world._sector]
	if profile=="performance":
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	else:
		# Keep the authored practical lights dominant while using the real HDR
		# irradiance and reflection contribution in the higher render profiles.
		env.ambient_light_source=Environment.AMBIENT_SOURCE_BG
		env.ambient_light_sky_contribution=.20
		env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
	target_sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	target_sky.radiance_size=Sky.RADIANCE_SIZE_64 if profile=="performance" else Sky.RADIANCE_SIZE_128
	if env.sky!=target_sky and env.sky.has_meta("iron_eclipse_hdr"):_apply_open_roof_profile(env.sky,profile)
	for root_name:String in ["ReforgeArchitecture","ReforgeForeground"]:
		var root:Node3D=world._generated.get_node_or_null(root_name)
		if root:
			var instance:=root.get_node_or_null("StructuralSilhouette") as MeshInstance3D
			if instance:
				var mat:=instance.material_override as StandardMaterial3D
				mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if profile=="performance" else BaseMaterial3D.SHADING_MODE_PER_PIXEL
				mat.normal_enabled=profile!="performance"
				if mat.normal_enabled and not mat.normal_texture:
					mat.normal_texture=load("res://assets/environment/reforge_surfaces/"+STEMS[world._sector]+"_normal.png")
					mat.normal_scale=.55
				elif not mat.normal_enabled:mat.normal_texture=null

## Real scene-linear eclipse, only for Iron City's breached-roof story reveal.
static func open_roof_sky(profile:String)->Sky:
	var sky:=Sky.new()
	if not _apply_open_roof_profile(sky,profile):return null
	sky.set_meta("iron_eclipse_hdr",true)
	return sky

static func _apply_open_roof_profile(sky:Sky,profile:String)->bool:
	var path:String=DIR+"iron_roof_open"+("_performance" if profile=="performance" else "")+".hdr"
	if not ResourceLoader.exists(path):path=DIR+"iron_roof_open.hdr"
	if not ResourceLoader.exists(path):return false
	var texture:=load(path) as Texture2D
	if not texture:return false
	var pan:=sky.sky_material as PanoramaSkyMaterial
	if not pan:pan=PanoramaSkyMaterial.new();sky.sky_material=pan
	pan.panorama=texture;pan.energy_multiplier=1.1
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size=Sky.RADIANCE_SIZE_64 if profile=="performance" else Sky.RADIANCE_SIZE_128
	return true
