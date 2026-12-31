extends Node3D
## Original metric environments for ScrapStorm — The Last Spark.
##
## This builder owns only environment children. Rebuilding a sector replaces
## generated geography, not the player, progression, HUD, or save files.
## Roads and open courts deliberately share a flat collision datum (Y=0);
## elevated architecture is either blocked by real collision or decorative.
## Repeated surfaces are batched by mesh/material; interactive salvage is
## NOT batched, so it can be removed individually without visual ghosts.

const FLOOR_SHADER = preload("res://assets/environment/sector_floor.gdshader")
const ORBITAL_DECK_LOW=preload("res://assets/environment/orbital_deck_mobile.gdshader")
const ORBITAL_DECK_HIGH=preload("res://assets/environment/orbital_deck_quality.gdshader")
const FLOOR_MOBILE = preload("res://assets/environment/sector_floor_mobile.gdshader")
const DEEP_FLOOR_MOBILE_LIT = preload("res://assets/environment/deep_floor_mobile_lit.gdshader")
const FROST_FLOOR_QUALITY=preload("res://assets/environment/frost_floor_quality.gdshader")
const FROST_DETAIL_PATH="res://assets/environment/frost_detail_mask.png"
const BATCH_MOBILE = preload("res://assets/environment/batch_mobile.gdshader")
const ORBIT_SKY = preload("res://assets/environment/orbit_sky.gdshader")
const ORBIT_PLANET = preload("res://assets/environment/orbit_planet.gdshader")
const HULL_SHAFT = preload("res://assets/environment/hull_light_shaft.gdshader")
const FORGE_SYSTEM=preload("res://world/lattice_forge_system.gd")
const HARBOR=preload("res://world/folded_harbor_design.gd")
const AFTERLIGHT = preload("res://world/afterlight_design.gd")
const SpatialPartition=preload("res://world/spatial_batch_partition.gd")
const WorldSigns=preload("res://world/world_sign_catalog.gd")
const MERIDIAN=preload("res://world/meridian_design.gd")
const PRISM_SYSTEM=preload("res://world/prism_link_system.gd")
const FOUNDRY=preload("res://world/iteration_foundry_design.gd")
const CINDER=preload("res://world/cinder_gyre_design.gd")
const INERTIA=preload("res://world/inertia_anchor_system.gd")
const ORISON=preload("res://world/orison_receivers.gd")
const ORISON_FINAL=preload("res://world/orison_final.gd")
const SECTOR_NAMES = [
	"Iron City", "Rust Desert", "Frost Garden", "The Deep", "Edge of the Ship", "Echolight Basin", "Folded Harbor", "Meridian Vault", "Cinder Gyre","Iteration Foundry","Orison Array"
]
const LANDMARKS = [
	"Lock 01 — Foundry Gate", "Lock 02 — Cinder Exchange",
	"Lock 03 — Seed Archive", "Lock 04 — Pressure Sanctum",
	"Lock 05 — Helm Observatory", "Witness Sanctuary", "Tide Ledger", "Meridian Archive", "Conservation Engine","Template Archive","Listening Station"
]
const WORLD_CODES = ["IC–01", "RD–02", "FG–03", "DP–04", "ES–05", "EL–06","FH–07","MV–08","CG–09","IF–10","OA–11"]
const BOUNDS = Rect2(-40.0, -40.0, 80.0, 80.0)
const ACCESS_LAYER = 1

var _generated: Node3D
var _static: StaticBody3D
var _visuals: Node3D
var _props: Node3D
var _meshes: Dictionary = {}
var _materials: Dictionary = {}
var _batches: Dictionary = {}
var _performance_meshes:Dictionary={}
var _harbor_deck_material:StandardMaterial3D
var _deep_seal_material:StandardMaterial3D
var _cinder_floor_material:StandardMaterial3D
var _foundry_floor_material:StandardMaterial3D
var _foundry_panel_indices:Dictionary={}
var _foundry_panel_faces:Array[Dictionary]=[]
var _foundry_panel_mobile:Array[MeshInstance3D]=[]
var _foundry_cradle:Node3D
var _foundry_cradle_low:=false
var _foundry_cradle_signal:MeshInstance3D
var _foundry_cradle_recovered:=false
var _cinder_machine_material:StandardMaterial3D
var _meridian_floor_material:StandardMaterial3D
var prism_system:Node3D
var inertia_system:Node3D
var orison_system:Node3D
var _sector := -1
var forge_system:Node3D
var _roof_shutters: Array[Node3D] = []
var _rotating_fixtures: Array[Dictionary] = []
var _cache_meshes: Array[Mesh] = []
var _cache_body_material: StandardMaterial3D
var _cache_mark_material: StandardMaterial3D
var _roof_tween: Tween
var _sector_environment: Environment
var _closed_sky: Sky
var _closed_fog_sky_affect := 1.0
var _counts := {}

## Last building report is diagnostic metadata, not game state.
var build_report: Dictionary = {}
var graphics_profile: String = "balanced"
var experimental_spatial_batches:bool="--qa-spatial-batches" in OS.get_cmdline_user_args()
var _floor_material: ShaderMaterial
var _frost_detail:Texture2D
var _render_batch_nodes: Array[MultiMeshInstance3D] = []
var _profile_applied := ""
const FINISH_PREFIXES := ["iron_city","rust_desert","frost_garden","pressure_deep","edge_of_ship","echolight","folded_harbor","meridian_vault","cinder_gyre","iteration_foundry"]
const FINISH_KEYS := ["dark","body","trim","inset","secondary","roof","oxide","burnished","light","solar","basalt","shale","obsidian","harbor_deck","harbor_trim","harbor_body","harbor_edge","meridian_porcelain","meridian_stone","cinder_steel","cinder_char","cinder_brass"]
const REFORGE_ART := preload("res://world/reforge_sector_art.gd")
const ORBITAL_HARDWARE:=preload("res://world/orbital_deck_art.gd")
const REFORGE_FOREGROUND := preload("res://world/reforge_foreground_art.gd")
var _suppress_replaced_visuals := false
const FINISH_PATH := "res://assets/environment/finishes/"
var _surface_maps:Dictionary = {}
var world_language:="en"


func build_sector(index: int, roof_breached := false,harbor_restored:=false,meridian_restored:=false,cinder_restored:=false,orison_final:=false) -> Dictionary:
	if index < 0 or index >= SECTOR_NAMES.size():
		push_warning("ScrapStorm: invalid sector index %s; world left unchanged." % index)
		return {}
	if is_instance_valid(_generated):
		remove_child(_generated)
		_generated.queue_free()
	_sector = index
	_suppress_replaced_visuals=false
	forge_system=null
	prism_system=null
	inertia_system=null
	orison_system=null
	_sector_environment=null
	_meridian_floor_material=null
	_frost_detail=null
	_deep_seal_material=null
	_cinder_floor_material=null
	_foundry_floor_material=null
	_foundry_panel_indices.clear();_foundry_panel_faces.clear();_foundry_panel_mobile.clear()
	_foundry_cradle=null;_foundry_cradle_signal=null;_foundry_cradle_recovered=false
	_cinder_machine_material=null
	_floor_material=null
	_roof_shutters.clear()
	_rotating_fixtures.clear()
	_cache_meshes.clear()
	if _roof_tween!=null and _roof_tween.is_valid():
		_roof_tween.kill()
	_materials.clear()
	_surface_maps.clear()
	_batches.clear()
	_performance_meshes.clear()
	_harbor_deck_material=null
	_render_batch_nodes.clear()
	_profile_applied=""
	_counts = {"instances": 0, "colliders": 0, "labels": 0, "destructibles": 0}
	_init_meshes()
	_generated = Node3D.new()
	_generated.name = "Sector_%02d" % (index + 1)
	add_child(_generated)
	_visuals = Node3D.new()
	_visuals.name = "StaticVisuals"
	_generated.add_child(_visuals)
	_static = StaticBody3D.new()
	_static.name = "WorldSolids"
	_static.collision_layer = ACCESS_LAYER
	_static.collision_mask = 0
	_generated.add_child(_static)
	_props = Node3D.new()
	_props.name = "InteractiveSalvage"
	_generated.add_child(_props)
	if index==10:return _build_orison(orison_final)
	_make_palette(index)
	var expansion:Dictionary={}
	_floor_material=null
	if index==5:
		expansion=AFTERLIGHT.populate(self)
	elif index==6:
		expansion=HARBOR.populate(self)
	elif index==7:
		expansion=MERIDIAN.populate(self)
	elif index==8:
		expansion=CINDER.populate(self)
	elif index==9:
		expansion=FOUNDRY.populate(self)
	else:
		_lighting(index)
		_floor(index)
		_suppress_replaced_visuals=index in [1,2,3]
		_perimeter(index)
		_suppress_replaced_visuals=false
		if index == 0:
			_ship_canopy(index)
			_pack_canopy()
		_route_markings(index)
		match index:
			0: _iron_city()
			1: _rust_desert()
			2: _frost_garden()
			3: _pressure_deep()
			4: _edge_of_ship()
		# A different resource distribution on clear side courts.
		_salvage_caches(index)
		_demolition_landmarks(index, roof_breached)
	_flush_batches()
	if index==6:
		forge_system=FORGE_SYSTEM.new();forge_system.name="LatticeForge";_generated.add_child(forge_system)
		forge_system.setup(expansion.forge_sockets,harbor_restored,graphics_profile)
	elif index==7:
		prism_system=PRISM_SYSTEM.new();prism_system.name="PrismLink";_generated.add_child(prism_system);prism_system.setup(meridian_restored,meridian_restored,graphics_profile)
	elif index==8:
		inertia_system=INERTIA.new();inertia_system.name="InertiaAnchor";_generated.add_child(inertia_system);inertia_system.setup(cinder_restored)
		_counts["dynamic_bridge_bodies"]=2;_counts["anchor_stations"]=5 if cinder_restored else 4
		if cinder_restored:expansion["spawn"]=Vector3(0,.15,-34.0)
	REFORGE_ART.install(self,index)
	REFORGE_FOREGROUND.install(self,index)
	if index==4:ORBITAL_HARDWARE.install(self)
	set_graphics_profile(graphics_profile)
	build_report = _counts.duplicate()
	build_report["batches"] = _batches.size()
	build_report["render_batches"] = _render_batch_nodes.size()
	build_report["sector"] = SECTOR_NAMES[index]
	build_report["landmark"] = LANDMARKS[index]
	if index>=5:
		expansion["build_report"]=build_report.duplicate()
		return expansion
	# Different court ordering encourages different routes without teleporting.
	var objective_routes = [
		[Vector2(0,19),Vector2(-14,10),Vector2(14,-1),Vector2(-13.5,-13),Vector2(0,-25.5)],
		[Vector2(-3,20),Vector2(15,12),Vector2(-16,-2),Vector2(14,-16),Vector2(0,-24)],
		[Vector2(0,22),Vector2(15,14),Vector2(14,-4),Vector2(-13,-17),Vector2(0,-23.5)],
		[Vector2(3,22),Vector2(-13,13),Vector2(13,1),Vector2(-13,-13),Vector2(0,-24.5)],
		[Vector2(-4,20),Vector2(14,15),Vector2(-14,-2),Vector2(12,-16),Vector2(0,-24)]
	]
	var objective_positions: Array[Vector3] = []
	for p: Vector2 in objective_routes[index]:
		objective_positions.append(Vector3(p.x,.15,p.y))
	var enemy_positions: Array[Vector3] = [
		Vector3(-6.0, 0.15, 14.0),
		Vector3(7.5, 0.15, 11.0),
		Vector3(-13.5, 0.15, -1.5),
		Vector3(14.5, 0.15, -13.5),
		Vector3(-5.0, 0.15, -20.5),
		Vector3(5.0, 0.15, -23.0)
	]
	return {
		"spawn": Vector3(0.0, 0.15, 32.0),
		"objective_positions": objective_positions,
		"enemy_positions": enemy_positions,
		"landmark": LANDMARKS[index],
		"bounds": BOUNDS,
		"sector_name": SECTOR_NAMES[index],
		"sector_code": WORLD_CODES[index],
		"build_report": build_report.duplicate()
	}

func _build_orison(final_stage:bool)->Dictionary:
	orison_system=ORISON_FINAL.new() if final_stage else ORISON.new();orison_system.name="CounterpartReceivers"
	# Select render assets before _ready, not after a hidden full-detail instantiation.
	orison_system.initial_render_profile=graphics_profile
	_generated.add_child(orison_system)
	var env:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#101323");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#c1cadc");e.ambient_light_energy=.48;env.environment=e;_generated.add_child(env);_sector_environment=e
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-52,-38,0);sun.light_energy=.75;sun.light_color=Color("#c4d5f2");_generated.add_child(sun)
	for z in ([11.0,0.0,-11.0] if final_stage else [29.0,11.0,0.0,-11.0]):
		var lamp:=OmniLight3D.new();lamp.position=Vector3(0,4,z);lamp.omni_range=12;lamp.light_energy=.65;lamp.light_color=Color("#f7c994");_generated.add_child(lamp)
	_counts["instances"]=orison_system.batched_count
	_counts["colliders"]=orison_system.find_children("*","CollisionShape3D",true,false).size()
	_counts["batches"]=orison_system.static_batches.size()
	_counts["render_batches"]=orison_system.static_batches.size()
	_counts["sector"]=SECTOR_NAMES[10];_counts["landmark"]=LANDMARKS[10]
	REFORGE_ART.install(self,10)
	build_report=_counts.duplicate();set_graphics_profile(graphics_profile)
	if final_stage:
		return {"spawn":ORISON_FINAL.START,"objective_positions":[ORISON_FINAL.CYAN,ORISON_FINAL.IVORY,ORISON_FINAL.BOSS,Vector3(8,.015,11),ORISON_FINAL.EXTRACTION],"enemy_positions":[Vector3(-6,.015,-8),Vector3(6,.015,-8),ORISON_FINAL.BOSS],"echo_position":Vector3(8,.015,11),"landmark":LANDMARKS[10],"bounds":Rect2(-12,-20,24,36),"sector_name":SECTOR_NAMES[10],"sector_code":WORLD_CODES[10],"build_report":build_report.duplicate()}
	var positions:Array[Vector3]=[]
	for room in ORISON.ROOMS:positions.append(room.a)
	positions.append(Vector3(5.3,.015,15.6));positions.append(Vector3(0,.015,-17.5))
	return {"spawn":ORISON.LOBBY_START,"objective_positions":positions,"enemy_positions":[Vector3(-5,.015,13),Vector3(5,.015,13),Vector3(0,.015,-17.8)],"echo_position":Vector3(5.3,.015,15.6),"landmark":LANDMARKS[10],"bounds":Rect2(-14,-19,28,58),"sector_name":SECTOR_NAMES[10],"sector_code":WORLD_CODES[10],"build_report":build_report.duplicate()}

func _make_mat(key: String, rgb: String, roughness_value: float, metallic_value := 0.0, emission_value := 0.0) -> void:
	var mat = StandardMaterial3D.new()
	mat.resource_name = "%s_%s" % [WORLD_CODES[_sector], key]
	mat.albedo_color = Color.html(rgb)
	mat.roughness = roughness_value
	mat.metallic = metallic_value
	if emission_value > 0.0:
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = emission_value
	_materials[key] = mat

func _make_palette(index: int) -> void:
	# Hull, structure, trims and luminous wayfinding form a consistent four-level
	# value hierarchy. The hues and finish belong to each sector.
	var palettes = [
		["0d202e","30475a","536978","192f44","d88f43","52aac3","8198a0","53423f","be653d","3a566b"],
		["352b2b","644c3d","947653","3c3840","d39148","5598a1","958e80","634236","b45b40","786350"],
		["1b303d","3b5b69","77989e","234452","84c5d0","58b7be","91adad","485b73","bd8063","66828a"],
		["14282b","344c49","72847f","1b3938","d5ac68","62c8c2","a2aaa2","594640","d27a51","415957"],
		["253642","657780","b6c0bc","344c5a","f1cc8d","74cbe5","b4ced1","58656f","d47557","829aa1"],
		["241f2e","525263","887685","322b3f","e5af65","54cbd1","b4c2d2","54405d","d38068","6b596d"],
		["152c30","35575a","80978e","1d3739","c7a96a","79bdaf","bdc8ba","415c4e","c27453","536e6b"],
		["232431","5c5f70","aaa49a","39384c","d4ad72","8ebfbd","c3c5ce","4e4358","d17e76","77778e"],
		["302323","514039","907b66","3e302d","dbaf6d","8dbdb1","b6a994","55453c","ca764c","695c50"],
		["172b34","3a5661","8395a0","263d48","CFA15C","6ABFC5","B6C1BF","434B47","BE7650","455B63"]
	]
	var p: Array = palettes[index]
	_make_mat("dark", p[0], 0.84, 0.15)
	_make_mat("body", p[1], 0.76, 0.18)
	_make_mat("trim", p[2], 0.64, 0.32)
	_make_mat("inset", p[3], 0.78, 0.25)
	_make_mat("warm", p[4], 0.47, 0.18, [0.42,0.34,0.38,0.49,0.49,.40,.31,.26,.32,.30][index])
	_make_mat("cool", p[5], 0.41, 0.15, [0.47,0.41,0.39,0.49,0.49,.50,.42,.24,.28,.28][index])
	_make_mat("light", p[6], 0.74, 0.12)
	_make_mat("organic", p[7], 0.92, 0.01)
	_make_mat("danger", p[8], 0.61, 0.12, 0.18)
	_make_mat("secondary", p[9], 0.83, 0.10)
	_make_mat("windowdark", "111f25", 0.42, 0.36)
	_make_mat("symbol", "e1c59c", 0.73, 0.03, 0.2)
	_make_mat("roof", ["102635","463b32","385865","172c2b","253642","342a42","1e373a","302b45","35282b","30434e"][index], .88, .12)
	_make_mat("oxide", ["775043","95633f","547483","755343","676e74","5e434c","735746","715763","805744","6b5a4c"][index], .86, .11)
	_make_mat("burnished", ["c18c59","ba8c57","78afb6","8e8a83","a8a69c","95785c","8e8e6c","a89987","b99773","b28f66"][index], .62, .36)
	_cache_body_material=StandardMaterial3D.new()
	_cache_body_material.resource_name="PackedSalvageBody"
	_cache_body_material.vertex_color_use_as_albedo=true
	_cache_body_material.vertex_color_is_srgb=true
	_cache_body_material.roughness=.76
	_cache_body_material.metallic=.18
	_cache_mark_material=_cache_body_material.duplicate()
	_cache_mark_material.resource_name="PackedSalvageMarking"
	_cache_mark_material.emission_enabled=true
	_cache_mark_material.emission=Color("#b76f37")
	_cache_mark_material.emission_energy_multiplier=.24
	if index == 2:
		_make_mat("crystal", "4d98a8", 0.40, 0.08, 0.08)
		_make_mat("crystal_tip", "92bec3", 0.38, 0.05, 0.07)
	elif index == 3:
		_make_mat("water", "286478", 0.24, 0.3, 0.04)
	elif index == 4:
		_make_mat("solar", "254d69", 0.32, 0.3)
		_make_mat("solarline", "91adba", 0.41, 0.32)
		_make_mat("dish","a9bec7",0.47,0.4)
		(_materials["dish"] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	elif index==5:
		_make_mat("basalt","524b59",.91,.02)
		_make_mat("shale","8d7b80",.94,.01)
		_make_mat("obsidian","313148",.83,.10)
		_make_mat("distant_ridge","66596e",.94,0)
		_make_mat("far_ridge","504c69",.96,0)
		_make_mat("crystal","426777",.54,.11,.045)
		_make_mat("crystal_dark","24434e",.56,.10,.025)
		_make_mat("crystal_tip","70d6d4",.37,.10,.25)
		_make_mat("amber","b59067",.45,.10,.28)
		(_materials["cool"] as StandardMaterial3D).emission_energy_multiplier=.14
		(_materials["warm"] as StandardMaterial3D).emission_energy_multiplier=.16

	elif index==6:
		_make_mat("harbor_deck","4b6463",.89,.13)
		_make_mat("harbor_body","315050",.77,.22)
		_make_mat("harbor_trim","a5a995",.61,.37)
		_make_mat("harbor_edge","264148",.84,.26)
		_make_mat("signal_green","84c5a4",.50,.08,.23)
	elif index==7:
		_make_mat("meridian_porcelain","a4a09f",.74,.10)
		_make_mat("meridian_stone","46475b",.87,.09)
		_make_mat("meridian_inlay","6c9098",.67,.12,.06)
		_make_mat("meridian_violet","9a83b7",.55,.05,.24)
		_make_mat("morning","dcc69f",.61,.12,.14)
	elif index==8:
		_make_mat("cinder_steel","404c48",.80,.16)
		_make_mat("cinder_char","272c30",.86,.13)
		_make_mat("cinder_brass","987a58",.70,.20)
		_make_mat("cinder_gold","c19a62",.54,.12,.19)
		_make_mat("cinder_coolant","303c48",.36,.22,.025)

	elif index==9:
		_make_mat("foundry_deck","41545c",.76,.14)
		_make_mat("foundry_slate","2e414d",.79,.21)
		_make_mat("foundry_bronze","947452",.62,.48)
		_make_mat("foundry_amber","d6ad71",.55,.09,.23)
		_make_mat("foundry_ink","122331",.86,.12)
		_make_mat("foundry_oxide","744c37",.77,.25)

func _init_meshes() -> void:
	if not _meshes.is_empty():
		return
	var cube = BoxMesh.new()
	cube.size = Vector3.ONE
	_meshes["cube"] = cube
	var cylinder = CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 12
	cylinder.rings = 0
	_meshes["cylinder"] = cylinder
	var octagon = CylinderMesh.new()
	octagon.top_radius = 0.5
	octagon.bottom_radius = 0.5
	octagon.height = 1.0
	octagon.radial_segments = 8
	octagon.rings = 0
	_meshes["octagon"] = octagon
	var hexagon = CylinderMesh.new()
	hexagon.top_radius = 0.5
	hexagon.bottom_radius = 0.5
	hexagon.height = 1.0
	hexagon.radial_segments = 6
	hexagon.rings = 0
	_meshes["hexagon"] = hexagon
	var tapered = CylinderMesh.new()
	tapered.top_radius = 0.34
	tapered.bottom_radius = 0.5
	tapered.height = 1.0
	tapered.radial_segments = 12
	tapered.rings = 0
	_meshes["tapered"] = tapered
	var cone = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 0
	_meshes["cone"] = cone
	var ring = TorusMesh.new()
	ring.inner_radius = 0.37
	ring.outer_radius = 0.5
	ring.rings = 24
	ring.ring_segments = 6
	_meshes["ring"] = ring
	var thin_ring = TorusMesh.new()
	thin_ring.inner_radius = .47
	thin_ring.outer_radius = .5
	thin_ring.rings = 32
	thin_ring.ring_segments = 6
	_meshes["thin_ring"] = thin_ring
	_meshes["dish"] = _parabolic_mesh()
	var ball = SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 20
	ball.rings = 10
	_meshes["sphere"] = ball

func _xf(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), pos)

func _record(kind: String, mat: String, xf: Transform3D) -> void:
	if _suppress_replaced_visuals:return
	var id = kind + ":" + mat
	if not _batches.has(id):
		_batches[id] = {"mesh": _meshes[kind], "material": _materials[mat], "transforms": []}
	_batches[id]["transforms"].append(xf)
	_counts["instances"] += 1

func _include(kind: String, pos: Vector3, size: Vector3, mat: String, rot := Vector3.ZERO) -> void:
	_record(kind, mat, _xf(pos, size, rot))

func _box(pos: Vector3, size: Vector3, mat: String, solid := false, rot := Vector3.ZERO) -> void:
	_include("cube", pos, size, mat, rot)
	if solid:
		_box_collision(pos, size, rot)

## Same full geometry remains in the Quality/ Balanced batches. Only the
## explicitly authored, collision-free wall trim rectangles are replaced in
## Performance by front faces at the exact original box surface.
func _foundry_panel_box(pos:Vector3,size:Vector3,mat:String,side:int)->void:
	var key:="cube:"+mat
	var index:int=0 if not _batches.has(key) else _batches[key].transforms.size()
	if not _foundry_panel_indices.has(key):_foundry_panel_indices[key]={}
	_foundry_panel_indices[key][index]=true
	_foundry_panel_faces.append({"position":pos,"size":size,"mat":mat,"side":side})
	_box(pos,size,mat)

func _build_foundry_mobile_panel_surfaces()->void:
	if not _foundry_panel_mobile.is_empty():return
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var n:=0
	for row in _foundry_panel_faces:
		var mat:StandardMaterial3D=_materials[row.mat]
		var p:Vector3=row.position;var size:Vector3=row.size;var s:float=float(row.side)
		p.z+=size.z*.5*s
		var a:=p+Vector3(-size.x*.5,-size.y*.5,0);var b:=p+Vector3(size.x*.5,-size.y*.5,0);var c:=p+Vector3(size.x*.5,size.y*.5,0);var d:=p+Vector3(-size.x*.5,size.y*.5,0)
		var vertices:Array=[a,d,c,a,c,b] if s>0 else [a,b,c,a,c,d]
		var tint:=mat.albedo_color;tint.a=1.0 if mat.emission_enabled else 0.0
		for v:Vector3 in vertices:
			st.set_normal(Vector3(0,0,s));st.set_color(tint);st.add_vertex(v)
		n+=1
	if n==0:return
	var material:=ShaderMaterial.new();material.shader=preload("res://assets/environment/foundry_panel_mobile.gdshader")

	var node:=MeshInstance3D.new();node.name="FoundryPanelFaces";node.mesh=st.commit();node.material_override=material;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visuals.add_child(node);_foundry_panel_mobile.append(node)
	_counts["foundry_panel_faces"]=_foundry_panel_faces.size()

func _box_collision(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	# Collision transforms remain unscaled, with exact shape size.
	var shape = BoxShape3D.new()
	shape.size = size
	var node = CollisionShape3D.new()
	node.shape = shape
	node.position = pos
	node.rotation = rot
	_static.add_child(node)
	_counts["colliders"] += 1

func _cyl_collision(pos: Vector3, diameter: float, height: float) -> void:
	var shape = CylinderShape3D.new()
	shape.radius = diameter * 0.5
	shape.height = height
	var n = CollisionShape3D.new()
	n.shape = shape
	n.position = pos
	_static.add_child(n)
	_counts["colliders"] += 1

func _column(pos: Vector3, diameter: float, height: float, mat: String, solid := false, kind := "cylinder") -> void:
	_include(kind, pos, Vector3(diameter, height, diameter), mat)
	if solid:
		_cyl_collision(pos, diameter, height)

func _beam(a: Vector3, b: Vector3, width: float, mat: String, kind := "cube", depth := -1.0) -> void:
	var d = b - a
	if d.length_squared() < 0.00001:
		return
	var thickness = width if depth < 0.0 else depth
	var basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(width, d.length(), thickness))
	_record(kind, mat, Transform3D(basis, (a+b)*0.5))

func _ring(pos: Vector3, diameter: float, mat: String, vertical := true, rot_y := 0.0) -> void:
	_include("ring", pos, Vector3(diameter, diameter, diameter), mat,
		Vector3(PI*0.5 if vertical else 0.0, rot_y, 0.0))

func _arch(cx: float, z: float, radius: float, spring: float, material: String, thickness: float, solid_legs: bool) -> void:
	var a = Vector3(cx+radius, spring, z)
	for i in range(1, 13):
		var theta = float(i) * PI / 12.0
		var b = Vector3(cx+cos(theta)*radius, spring+sin(theta)*radius, z)
		_beam(a,b,thickness,material,"cube",thickness*1.3)
		a = b
	for side in [-1,1]:
		var x = cx + radius*side
		_box(Vector3(x,spring*.5,z), Vector3(thickness,spring,thickness*1.3), material, solid_legs)
		_box(Vector3(x,0.42,z),Vector3(thickness*1.75,.84,thickness*1.75),"dark",solid_legs)

func _label(value: String, pos: Vector3, size: float, tint: String, yaw := 0.0) -> void:
	var label = Label3D.new()
	label.font=preload("res://assets/ui/fonts/world_latin.tres")
	label.name = "Wayfinding"
	label.text = value
	label.position = pos
	label.rotation.y = yaw
	label.font_size = 60
	label.outline_size = 8
	label.pixel_size = size / 60.0
	label.set_meta("sign_size_m",size)
	label.modulate = (_materials[tint] as StandardMaterial3D).albedo_color
	label.outline_modulate = Color(0.016,0.022,0.028,1.0)
	label.double_sided = false
	WorldSigns.register(label);WorldSigns.apply(label,world_language)
	_visuals.add_child(label)
	_counts["labels"] += 1

## Translate existing in-world signs without recreating the level. Numeric
## equipment identifiers and intentional dual-language plaques remain intact.
func set_static_sign_language(language:String)->void:
	var next:="ar" if language=="ar" else "en"
	if next==world_language:return
	world_language=next
	if not is_instance_valid(_generated):return
	for label:Label3D in _generated.find_children("*","Label3D",true,false):
		if label.has_meta("sign_original"):WorldSigns.apply(label,world_language)

func _flush_batches() -> void:
	for node in _render_batch_nodes:
		if is_instance_valid(node):
			_visuals.remove_child(node)
			node.queue_free()
	_render_batch_nodes.clear()
	if _sector==9:
		_build_foundry_mobile_panel_surfaces()
		for panel in _foundry_panel_mobile:panel.visible=graphics_profile=="performance"
	if graphics_profile=="performance":
		var groups:Dictionary={}
		for key in _batches:
			var rec:Dictionary=_batches[key]
			var mat:StandardMaterial3D=rec["material"]
			# The open parabolic dish requires its two-sided material.
			if mat.cull_mode==BaseMaterial3D.CULL_DISABLED:
				_add_render_batch("special_"+str(key),rec["mesh"],rec["material"],rec["transforms"],[])
				continue
			var kind:String=str(key).get_slice(":",0)
			var group:=kind+":glow" if mat.emission_enabled else kind+":opaque"
			if not groups.has(group):groups[group]={"mesh":rec["mesh"],"transforms":[],"colors":[],"glow":mat.emission_enabled}
			var data:Dictionary=groups[group]
			if _sector==9 and _foundry_panel_indices.has(key):
				var excluded:Dictionary=_foundry_panel_indices[key]
				for i in rec["transforms"].size():
					if excluded.has(i):continue
					data["transforms"].append(rec["transforms"][i]);data["colors"].append(mat.albedo_color)
			else:
				data["transforms"].append_array(rec["transforms"])
				for t in rec["transforms"]:data["colors"].append(mat.albedo_color)
		for group in groups:
			var rec:Dictionary=groups[group]
			if rec["transforms"].is_empty():continue
			var mat:=ShaderMaterial.new();mat.shader=BATCH_MOBILE
			mat.set_shader_parameter("glow",0.4 if rec["glow"] else 0.0)
			_add_render_batch(str(group),_performance_mesh(str(group),rec["mesh"]),mat,rec["transforms"],rec["colors"])
		return
	var names: Array = _batches.keys()
	names.sort()
	for key in names:
		var record: Dictionary = _batches[key]
		var transforms: Array = record["transforms"]
		_add_render_batch(str(key),record["mesh"],record["material"],record["transforms"],[])

## Selective mobile geometry budget: only costly Afterlight rock strata
## and thin luminous veins use a lower geometry mesh. Quality is unchanged.
func _performance_mesh(group:String,source:Mesh)->Mesh:
	if _sector not in [3,5]:return source
	if _performance_meshes.has(group):return _performance_meshes[group]
	var kind:=group.get_slice(":",0)
	var result:Mesh=source
	if _sector==3:
		# The Deep mobile tank bands retain the original cross section and
		# exact sampled bounds. 20 circumferential segments instead of 24;
		# elevated caps retain all latitude rings, reduce only longitude.
		# Native AABB witness rejects any extent change.
		if kind=="ring":
			var ring:=TorusMesh.new();ring.inner_radius=.37;ring.outer_radius=.5;ring.rings=20;ring.ring_segments=6;result=ring
		elif kind=="sphere":
			var cap:=SphereMesh.new();cap.radius=.5;cap.height=1.0;cap.radial_segments=16;cap.rings=10;result=cap
		_performance_meshes[group]=result
		return result
	var family:=[ "basalt_rock","shale_rock","obsidian_rock" ].find(kind)
	if family>=0:result=AFTERLIGHT._rough_rock(family,false,true)
	elif group=="cylinder:glow":
		var cylinder:=CylinderMesh.new();cylinder.top_radius=.5;cylinder.bottom_radius=.5;cylinder.height=1.0;cylinder.radial_segments=8;cylinder.rings=0;result=cylinder
	_performance_meshes[group]=result
	return result

func set_spatial_batch_experiment(enabled:bool)->void:
	if experimental_spatial_batches==enabled:return
	experimental_spatial_batches=enabled
	if _sector==5 and graphics_profile=="performance" and is_instance_valid(_generated):
		_flush_batches()
		if not build_report.is_empty():build_report["render_batches"]=_render_batch_nodes.size()

func _add_render_batch(key:String,mesh:Mesh,material:Material,transforms:Array,colors:Array)->void:
	if experimental_spatial_batches and _sector==5 and graphics_profile=="performance":
		var groups:=SpatialPartition.cells(mesh,transforms)
		if not groups.is_empty():
			for cell in groups:
				var poses:Array=[]
				var tints:Array=[]
				for i in groups[cell]:
					poses.append(transforms[i])
					if not colors.is_empty():tints.append(colors[i])
				_make_render_batch(key+":"+str(cell),mesh,material,poses,tints)
			return
	_make_render_batch(key,mesh,material,transforms,colors)

func _make_render_batch(key:String,mesh:Mesh,material:Material,transforms:Array,colors:Array)->void:
	var multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=not colors.is_empty()
	multimesh.mesh=mesh
	multimesh.instance_count=transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i,transforms[i])
		if multimesh.use_colors:multimesh.set_instance_color(i,colors[i])
	var node=MultiMeshInstance3D.new()
	node.name="Batch_"+key.replace(":","_")
	node.multimesh=multimesh
	node.material_override=material
	if graphics_profile=="performance":node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visuals.add_child(node)
	_render_batch_nodes.append(node)

## One resource trio per active sector. Static collision geometry, material
## identities, instance count and emissive wayfinding all remain unchanged.
## The mobile performance path never binds these textures.
func _apply_surface_finish(profile:String)->void:
	# Foundry has a dedicated planar material, not wall triplanar floor tiles.
	if _sector==9:return
	var use_albedo:=profile!="performance"
	var use_quality:=profile=="quality"
	if use_albedo:
		var prefix:String=FINISH_PREFIXES[_sector]
		var required:=["albedo","normal","rough"] if use_quality else ["albedo"]
		for suffix in required:
			if _surface_maps.has(suffix):continue
			var path:String=FINISH_PATH+prefix+"_"+suffix+".png"
			if ResourceLoader.exists(path):
				_surface_maps[suffix]=load(path)
	for key in FINISH_KEYS:
		var m:StandardMaterial3D=_materials.get(key)
		if m==null:continue
		m.albedo_texture=_surface_maps.get("albedo") if use_albedo else null
		m.uv1_triplanar=use_albedo
		m.uv1_world_triplanar=use_albedo
		m.uv1_scale=Vector3.ONE*(0.70 if _sector!=4 else 1.1)
		m.roughness_texture=_surface_maps.get("rough") if use_quality else null
		m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.normal_enabled=use_quality and _surface_maps.has("normal")
		m.normal_texture=_surface_maps.get("normal") if use_quality else null
		m.normal_scale=[.27,.48,.24,.35,.27,.34,.31,.30,.32,.30][_sector]*(.62 if key in ["trim","burnished","light","solar"] else 1.0)
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if _sector==5 and _materials.has("terrain"):
		var ground:StandardMaterial3D=_materials["terrain"]
		ground.albedo_texture=_surface_maps.get("albedo") if use_albedo else null
		ground.normal_enabled=use_quality and _surface_maps.has("normal")
		ground.normal_texture=_surface_maps.get("normal") if use_quality else null
		ground.normal_scale=.34
		ground.roughness_texture=_surface_maps.get("rough") if use_quality else null
		ground.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		ground.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if not use_quality:
		_surface_maps.erase("normal")
		_surface_maps.erase("rough")
	if not use_albedo:
		_surface_maps.clear()

## Keep original destructible mesh parts for physical debris. The mobile
## renderer submits a combined mesh per existing material only while intact.
func _set_support_render_profile(low:bool)->void:
	if not is_instance_valid(_props):return
	for support in _props.get_children():
		if not support is StaticBody3D or bool(support.get_meta("is_salvage_cache",false)):continue
		if not support.has_meta("story_support"):continue
		var cache:Node3D=support.get_node_or_null("MobileMaterialCache")
		if low and cache==null:
			cache=Node3D.new();cache.name="MobileMaterialCache"
			support.add_child(cache)
			var by_material:Dictionary={}
			for part in support.get_children():
				if not part is MeshInstance3D or part.mesh==null or part.material_override==null:continue
				var material:Material=part.material_override
				var key:=material.get_instance_id()
				if not by_material.has(key):by_material[key]=[]
				by_material[key].append(part)
			var serial:=0
			for key in by_material:
				var parts:Array=by_material[key]
				if parts.size()<2:continue
				var merged:=MeshInstance3D.new()
				merged.name="CombinedMaterial_%02d"%serial
				merged.mesh=_join_mesh_parts(parts,false)
				merged.material_override=parts[0].material_override
				merged.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				merged.set_meta("render_cache_only",true)
				cache.add_child(merged)
				for part in parts:part.set_meta("mobile_combined_source",true)
				serial+=1
		if cache!=null:cache.visible=low
		for part in support.get_children():
			if part is MeshInstance3D and bool(part.get_meta("mobile_combined_source",false)):part.visible=not low

func _set_static_sign_range(low:bool)->void:
	for label in _generated.find_children("*","Label3D",true,false):
		if not label.has_meta("sign_size_m"):continue
		var physical:float=float(label.get_meta("sign_size_m"))
		# Cull unreadable distant static signage, not dynamic mission markers.
		# Conservative minimum 24m; large signs remain much farther.
		label.visibility_range_end=clampf(physical*78.0,24.0,65.0) if low else 0.0
		label.visibility_range_end_margin=3.0 if low else 0.0
		label.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

func set_graphics_profile(profile:String)->void:
	var next:String=profile if profile in ["performance","balanced","quality"] else "balanced"
	var rebatch:=next!=graphics_profile
	graphics_profile=next
	if not is_instance_valid(_generated) or _profile_applied==next:return
	var low:=next=="performance"
	if _sector==10:
		if is_instance_valid(orison_system):orison_system.set_render_profile(next)
		if is_instance_valid(_generated):
			for light in _generated.find_children("*","OmniLight3D",true,false):light.visible=not low
			for light in _generated.find_children("*","DirectionalLight3D",true,false):light.shadow_enabled=false
			if _sector_environment:_sector_environment.ambient_light_energy=.62 if low else .48
		REFORGE_ART.apply_profile(self,next)
		_profile_applied=next
		return
	_apply_surface_finish(next)
	_apply_deep_panel_profile(next)
	if _sector==4:ORBITAL_HARDWARE.apply_profile(self,next)
	if _sector==6:
		HARBOR.apply_deck_profile(self,next)
	elif _sector==7:
		MERIDIAN.apply_floor_profile(self,next)
		if is_instance_valid(prism_system):prism_system.set_render_profile(next)
	elif _sector==8:
		CINDER.apply_floor_profile(self,next)
	elif _sector==9:
		FOUNDRY.apply_floor_profile(self,next)
		FOUNDRY.apply_cradle_profile(self,next)
	_set_support_render_profile(low)
	_set_static_sign_range(low)
	if rebatch:_flush_batches()
	for mat:StandardMaterial3D in _materials.values():
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if low else BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if _cache_body_material:
		for mat in [_cache_body_material,_cache_mark_material]:
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if _floor_material:
		# Keep original uniforms; both shader variants declare the identical set.
		var params:Dictionary={}
		for k in ["sector_style","base_color","accent_color","seam_color","tile_scale","roughness_value","metalness"]:
			params[k]=_floor_material.get_shader_parameter(k)
		_floor_material.shader=_floor_shader_for(_sector,low)
		for k in params:_floor_material.set_shader_parameter(k,params[k])
		if _sector==2:
			if low:_frost_detail=null
			else:
				if _frost_detail==null:_frost_detail=load(FROST_DETAIL_PATH)
				_floor_material.set_shader_parameter("frost_detail",_frost_detail)
	if _sector_environment:
		_sector_environment.ambient_light_energy=([.40,.32,.38,.38,.43,.41,.43,.41,.32,.42][_sector]+.18) if low else [.40,.32,.38,.38,.43,.41,.43,.41,.32,.42][_sector]
		_sector_environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED if low else Environment.REFLECTION_SOURCE_BG
	for light in _generated.find_children("*","DirectionalLight3D",true,false):
		light.shadow_enabled=not low
		# The bright exterior deck clipped too much white ceramic in the
		# quality A/B frame. Keep mobile lighting unchanged for device parity.
		if _sector==4:light.light_energy=1.15 if low else .88
	for light in _generated.find_children("*","OmniLight3D",true,false):
		light.visible=not low
	for shaft in _generated.find_children("AtmosphereShaft","MeshInstance3D",true,false):
		shaft.visible=not low
	if is_instance_valid(forge_system):forge_system.set_profile(next)
	if is_instance_valid(inertia_system):inertia_system.set_profile(next)
	REFORGE_ART.apply_profile(self,next)
	if _sector==3:
		_sector_environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		_sector_environment.ambient_light_energy=.085 if low else .055
		_sector_environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
		_sector_environment.background_mode=Environment.BG_COLOR
		_sector_environment.background_color=Color("#03070b")
		_sector_environment.fog_light_color=Color("#0b1720")
		for light in _generated.find_children("*","DirectionalLight3D",true,false):light.light_energy=.045
		for light in _generated.find_children("*","OmniLight3D",true,false):
			light.visible=true
			light.light_energy=minf(light.light_energy,.23)
	_profile_applied=next

func set_foundry_cradle_recovered(recovered:bool)->void:
	if _sector!=9:return
	_foundry_cradle_recovered=recovered
	if is_instance_valid(_foundry_cradle_signal):_foundry_cradle_signal.visible=recovered

func _floor_shader_for(index:int,low:bool)->Shader:
	if index==4:return ORBITAL_DECK_LOW if low else ORBITAL_DECK_HIGH
	if index==2 and not low:return FROST_FLOOR_QUALITY
	# The 80m floor is one two-triangle quad. Vertex lighting samples only
	# its corners, which are outside the short player light cone.
	# Preserve the mobile material palette and fragment cost; evaluate light
	# at the actual pixel only in the one dark sector that requires it.
	if index==3 and low:return DEEP_FLOOR_MOBILE_LIT
	return FLOOR_MOBILE if low else FLOOR_SHADER

func _floor(index: int) -> void:
	var colors = [
		["182b38","354c5a","10202b"],
		["554332","84694b","35291e"],
		["294859","4b7782","1f3f50"],
		["253a42","4b686c","16262c"],
		["415560","8f9b9a","2a3945"]
	]
	var material = ShaderMaterial.new()
	material.shader = _floor_shader_for(index,graphics_profile=="performance")
	if index==2 and graphics_profile!="performance":
		_frost_detail=load(FROST_DETAIL_PATH)
		material.set_shader_parameter("frost_detail",_frost_detail)
	_floor_material=material
	material.set_shader_parameter("sector_style",index)
	material.set_shader_parameter("base_color", Color.html(colors[index][0]))
	material.set_shader_parameter("accent_color", Color.html(colors[index][1]))
	material.set_shader_parameter("seam_color", Color.html(colors[index][2]))
	material.set_shader_parameter("tile_scale", [1.85,2.5,3.7,2.2,3.1][index])
	material.set_shader_parameter("roughness_value", [.83,.94,.52,.65,.6][index])
	material.set_shader_parameter("metalness",[.23,.02,.08,.26,.32][index])
	var plane = PlaneMesh.new()
	plane.size = Vector2(80.0,80.0)
	var ground = MeshInstance3D.new()
	ground.name = "MetricalSurface"
	ground.mesh = plane
	ground.material_override = material
	_visuals.add_child(ground)
	_box_collision(Vector3(0,-0.3,0),Vector3(80.0,0.6,80.0))
	# Preserve navigation symbols but give ground-level composition real variety.
	# All replacements are flush inlays; the original floor collider stays intact.
	match index:
		0,4:
			for side in [-1,1]:
				_box(Vector3(side*7.0,.011,0.0),Vector3(.18,.02,73.0),"secondary")
				_box(Vector3(side*7.33,.016,0.0),Vector3(.07,.03,73.0),"cool" if index==4 else "warm")
			for z in [-19.0,1.0,19.0]:
				for side in [-1,1]:
					_box(Vector3(side*15.7,.018,z+3.9),Vector3(15.5,.03,.10),"secondary")
					_box(Vector3(side*15.7,.018,z-3.9),Vector3(15.5,.03,.10),"secondary")
		1:
			# Fragments of the buried freight track, not painted city lanes.
			for side in [-1.,1.]:
				for z in [-28.,-17.,-3.,12.,29.]:
					_box(Vector3(side*4.8,.012,z),Vector3(.24,.024,5.5+2.0*sin(z)),"oxide")
					_box(Vector3(side*4.4,.018,z),Vector3(.07,.022,3.2),"secondary")
		2:
			# Radial energy channels trace the conservatory's branching growth.
			for side in [-1.,1.]:
				for z in [-23.,-6.,11.,28.]:
					_box(Vector3(side*8,.019,z),Vector3(12,.023,.12),"cool",false,Vector3(0,side*.31,0))
					_box(Vector3(side*14,.018,z+2.4),Vector3(3.5,.023,.10),"secondary",false,Vector3(0,-side*.40,0))
		3:
			# Transverse rib-and-grille path through the pressure vessel.
			for z in [-30.,-19.,-8.,3.,14.,25.]:
				_box(Vector3(0,.015,z),Vector3(15,.025,.18),"secondary")
				for x in [-7.,7.]:
					_box(Vector3(x,.021,z+.4),Vector3(.8,.025,1.0),"warm")
	for z in range(-31,32,8):
		_waymark(Vector3(0.0,.033,float(z)),"cool" if index in [2,3,4] else "symbol")

func _waymark(pos: Vector3, tint: String) -> void:
	# Inlaid chevron facing toward the destination (-Z).
	_box(pos + Vector3(-.30,0,.12), Vector3(.14,.025,.73), tint,false,Vector3(0,-.62,0))
	_box(pos + Vector3(.30,0,.12), Vector3(.14,.025,.73), tint,false,Vector3(0,.62,0))
	_box(pos + Vector3(0,0,.63),Vector3(.95,.025,.07),tint)

func _lighting(index: int) -> void:
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	if index == 4:
		var sky_mat = ShaderMaterial.new()
		sky_mat.shader = ORBIT_SKY
		sky.sky_material = sky_mat
	else:
		var sky_mat = ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color.html(["101f34","3f352f","29485c","0e2133"][index])
		sky_mat.sky_horizon_color = Color.html(["24384d","675142","4e6b7b","31495d"][index])
		sky_mat.ground_bottom_color = Color.html(["10202b","342b25","243a48","152832"][index])
		sky_mat.ground_horizon_color = Color.html(["24384d","675142","4e6b7b","31495d"][index])
		sky_mat.sun_angle_max = 0.0
		sky.sky_material = sky_mat
	env.sky = sky
	_closed_sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.html(["91afc8","c3b4a6","b1cbd6","88b6cb","b4c4de"][index])
	env.ambient_light_energy = [.40,.32,.38,.38,.43][index]
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = index != 4
	env.fog_light_color = Color.html(["243e54","594230","3c596a","183631","4a6470"][index])
	env.fog_density = [.006,.0065,.006,.0085,0.0][index]
	_closed_fog_sky_affect=env.fog_sky_affect
	_sector_environment = env
	var world_environment = WorldEnvironment.new()
	world_environment.name = "SectorAtmosphere"
	world_environment.environment = env
	_generated.add_child(world_environment)
	var key = DirectionalLight3D.new()
	key.name = "DirectionalLight3D"
	key.rotation_degrees = Vector3(-48.0,-28.0 if index != 1 else 48.0,0.0)
	key.light_color = Color.html(["ffdfb4","f6e3cc","dfedf6","c1d7c3","cae4ff"][index])
	key.light_energy = [.73,.68,.70,.75,1.15][index]
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 65.0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_generated.add_child(key)
	# Two localized low-energy practicals, no shadow-map multiplication.
	_practical(Vector3(-10,4,-15), "cool", 11.0, 1.0)
	_practical(Vector3(8,4,16), "warm", 11.0, 1.1)
	if index == 0:
		_practical(Vector3(-4.8,3.6,25), "warm", 9.2, 1.5)
		_practical(Vector3(4.5,4.0,5.5), "cool", 8.7, 1.25)
		_practical(Vector3(0,5.1,-28.5), "warm", 11.0, 1.5)
		_visual_shaft(Vector3(-5.4,6.5,15.0),13.0,8.5,Color("#d28e42"),.072)
		_visual_shaft(Vector3(5.4,6.5,-5.0),13.0,8.0,Color("#4a9ac8"),.064)
	elif index == 3:
		_visual_shaft(Vector3(-5.4,6.3,15.0),12.5,5.5,Color("#427eaa"),.058)
		_visual_shaft(Vector3(5.4,6.3,-5.0),12.5,5.5,Color("#9f566f"),.050)

func _practical(pos: Vector3, color_key: String, range_value: float, energy: float) -> void:
	var light = OmniLight3D.new()
	light.position = pos
	light.light_color = (_materials[color_key] as StandardMaterial3D).albedo_color
	light.omni_range = range_value
	light.light_energy = energy
	light.shadow_enabled = false
	_generated.add_child(light)

func _perimeter(index: int) -> void:
	# Clearly visible physical boundaries. The Deck's north boundary is a
	# transparent-to-vision rail with an actual collision, not an invisible wall.
	var wall_height: float = [8.0,6.0,7.3,9.0,3.0][index]
	for side in [-1,1]:
		var x = side*39.0
		_box(Vector3(x,wall_height*.5,0),Vector3(2.0,wall_height,80.0),"dark",true)
		_box(Vector3(x-side*1.2,.7,0),Vector3(.45,1.4,79.0),"trim")
		for z in range(-35,36,10):
			var h = wall_height + (2.0 if int(z/10.0)%2 == 0 else 0.5)
			_box(Vector3(x-side*.35,h*.5,float(z)),Vector3(2.0,h,2.5),"body")
			_box(Vector3(x-side*1.43,1.75,float(z)),Vector3(.12,.55,1.3),"cool")
			_box(Vector3(x-side*.8,wall_height-.65,float(z)+3.5),Vector3(.5,.28,7.0),"secondary")
	# Behind spawn and beyond the Lock; Deck remains visually open to orbit.
	var back_height: float = 5.0 if index != 4 else 2.25
	_box(Vector3(0,back_height*.5,39.0),Vector3(80.0,back_height,2.0),"dark",true)
	_box(Vector3(0,back_height-.15,37.7),Vector3(79.0,.3,.52),"trim")
	var front_height: float = 6.0 if index != 4 else 2.10
	if index == 4:
		_box_collision(Vector3(0,front_height*.5,-39.0),Vector3(80.0,front_height,1.25))
		_box(Vector3(0,.28,-39.0),Vector3(80.0,.56,1.2),"dark")
		_box(Vector3(0,1.85,-39.0),Vector3(80.0,.28,.38),"trim")
		for x in range(-38,39,4):
			_box(Vector3(float(x),1.15,-39.0),Vector3(.32,1.7,.70),"body")
	else:
		_box(Vector3(0,front_height*.5,-39.0),Vector3(80.0,front_height,2.0),"dark",true)
		_box(Vector3(0,front_height-.15,-37.7),Vector3(79.0,.3,.52),"trim")
		for x in range(-34,35,8):
			_box(Vector3(float(x),3.2,-37.65),Vector3(1.5,4.8,.8),"body")
			_box(Vector3(float(x),2.4,-37.16),Vector3(.55,1.2,.14),"warm")
	# Only Iron retains this industrial structural language; other sectors have their own authored reforge assemblies.
	if index == 0:
		for z in [-29.0,-9.0,11.0]:
			var h: float = [20.0,23.0,19.0,17.0][index]
			_beam(Vector3(-39,h*.43,z),Vector3(-27,h,z),1.0,"body")
			_beam(Vector3(27,h,z),Vector3(39,h*.43,z),1.0,"body")
			_beam(Vector3(-27,h,z),Vector3(27,h,z),1.2,"dark", "cube",1.2)
			_beam(Vector3(-27,h-1.9,z),Vector3(27,h-1.9,z),.44,"trim")
			for x in range(-24,25,8):
				_beam(Vector3(float(x)-3.5,h-1.9,z),Vector3(float(x)+3.5,h,z),.28,"body")
			_box(Vector3(0,h-2.15,z),Vector3(13,.18,.64),"warm" if index in [0,1] else "cool")
	# Entry identifier visible when turning back toward access.
	_label(WORLD_CODES[index],Vector3(0,2.1,37.52),0.48,"symbol",PI)

func _street_lamp(x: float, z: float, height: float, tint: String) -> void:
	_box(Vector3(x,.24,z),Vector3(.9,.48,.9),"dark",true)
	_column(Vector3(x,height*.5,z),.28,height,"trim",true,"octagon")
	_beam(Vector3(x,height-.2,z),Vector3(x-signf(x)*1.45,height-.2,z),.22,"body")
	_box(Vector3(x-signf(x)*1.32,height-.32,z),Vector3(1.0,.32,.65),"dark")
	_box(Vector3(x-signf(x)*1.32,height-.52,z),Vector3(.84,.15,.49),tint)

func _iron_city() -> void:
	_city_foundry(Vector3(-28,0,24.0),16.0,0)
	_city_archive(Vector3(-28,0,3.8),21.5,-1)
	_city_crane(Vector3(-28,0,-19.5),19.0,-1)
	_city_habitat(Vector3(28,0,24.5))
	_city_foundry(Vector3(29,0,2.8),22.5,1)
	_city_archive(Vector3(28,0,-19.0),15.5,1)
	for side in [-1,1]:
		for z in [28.0,9.0,-9.0,-24.0]:
			_street_lamp(side*9.7,z,4.6,"warm")
		# Over-the-street railway mounted on exterior supports, above the combat path.
		_box(Vector3(side*24,8.2,0),Vector3(2.4,.75,66),"dark")
		_box(Vector3(side*24,8.63,0),Vector3(2.1,.18,66),"trim")
		for z in [-27.0,-5.0,17.0,31.0]:
			_box(Vector3(side*24,4.0,z),Vector3(1.05,8,1.05),"body",true)
			_box(Vector3(side*24,2.0,z),Vector3(1.3,1.6,1.3),"inset")
	# Foundry Lock: layered blast door and a large suspended ring.
	_gate_base("FOUNDRY / 01", "warm", 11.5, 12.0, -33.0, true)
	_box(Vector3(0,5.2,-35.4),Vector3(8.1,10.4,2.9),"dark",true)
	_ring(Vector3(0,6.9,-33.8),10.2,"body")
	_ring(Vector3(0,6.9,-33.4),8.8,"warm")
	_ring(Vector3(0,6.9,-33.2),6.8,"inset")
	for x in [-6.2,6.2]:
		_beam(Vector3(x,2,-33.1),Vector3(x*.62,10.9,-33.1),.8,"trim")
		_box(Vector3(x,1.4,-32.2),Vector3(2.1,2.8,2.1),"body",true)
	_box(Vector3(0,3.2,-32.0),Vector3(1.55,.72,.26),"cool")
	# Separate the lock identifier from the already existing gate title; the
	# actual A/B render showed the old co-centred text overlapping.
	_box(Vector3(4.0,11.25,-32.02),Vector3(3.6,.65,.14),"inset")
	_label("LOCK  0 1",Vector3(4.0,11.25,-31.92),.48,"symbol")
	# Large radial pin housings and angular crown break a generic glowing circle.
	for k in range(10):
		var a = TAU*float(k)/10.0
		var pos = Vector3(cos(a)*5.0,6.9+sin(a)*5.0,-32.65)
		_box(pos,Vector3(.70,.92,.64),"oxide",false,Vector3(0,0,a+PI*.5))
		_box(pos+Vector3(0,0,.40),Vector3(.38,.43,.18),"burnished",false,Vector3(0,0,a+PI*.5))
	for side in [-1,1]:
		_beam(Vector3(side*8.3,1.2,-33.1),Vector3(side*5.6,13.1,-34.05),1.38,"dark")
		_beam(Vector3(side*8.3,1.2,-32.78),Vector3(side*5.6,13.1,-33.73),.26,"burnished")
		_box(Vector3(side*8.3,.67,-33.1),Vector3(2.6,1.34,2.7),"oxide",true)
	_box(Vector3(0,6.9,-30.95),Vector3(4.1,.32,.32),"burnished",false,Vector3(0,0,.785))
	_box(Vector3(0,6.9,-30.95),Vector3(4.1,.32,.32),"burnished",false,Vector3(0,0,-.785))
	_label("SUSPENDED  SKY",Vector3(0,2.45,-31.8),.28,"symbol")
	_city_service_cart(Vector3(-19.1,0,30.3), -.18)
	_city_service_cart(Vector3(19.3,0,-7.2), .35)
	_cover_barrier(Vector3(-9.55,0,6.1),-.24)
	_cover_barrier(Vector3(9.55,0,-11.7),.22)
	for side in [-1,1]:
		_maintenance_bundle(Vector3(side*18.8,0,-28.1),side)
		_maintenance_bundle(Vector3(side*19.4,0,19.3),-side)

func _gate_base(title: String, tint: String, width: float, height: float, z: float, forward_title:bool=false) -> void:
	for side in [-1,1]:
		var x = side*width*.53
		_box(Vector3(x,.56,z),Vector3(3.25,1.12,5.3),"dark",true)
		_box(Vector3(x,height*.47,z-1),Vector3(2.6,height*.94,3.5),"body",true)
		_box(Vector3(x,height*.45,z+.84),Vector3(1.65,height*.73,.32),"inset")
		_box(Vector3(x,height*.56,z+1.04),Vector3(.48,height*.49,.16),tint)
	_box(Vector3(0,height,z-1.3),Vector3(width+3.0,1.2,3.0),"trim")
	_box(Vector3(0,height,z+.32),Vector3(width,0.63,.35),"dark")
	if forward_title:
		_box(Vector3(0,height+.34,z+.97),Vector3(4.6,.66,.14),"dark")
		_label(title,Vector3(0,height+.34,z+1.07),.42,"symbol")
	else:
		_label(title, Vector3(0,height,z+.62),.42,"symbol")

func _rust_desert() -> void:
	for side in [-1,1]:
		for j in range(3):
			var z = [23.8,3.0,-19.5][j]
			var h = [10.6,15.3,12.5][j]+(1.9 if side>0 else 0.0)
			if side < 0 and j == 0:
				_rust_excavator(Vector3(side*28,0,z))
			else:
				_refinery(Vector3(side*28,0,z),h,j)
		for z in [30.0,7.0,-15.0,-25.0]:
			# Dust lamps and cargo bollards.
			_street_lamp(side*11.0,z,4.3,"warm")
		# Rust Desert sediment dunes are at the far edge, behind structural
		# boundaries. Their physical base keeps the player out of geometry.
		for j in range(4):
			var z = -31.0 + j*20.0
			_include("sphere",Vector3(side*34.9,-.35,z),Vector3(7.0,3.5,14.8),"secondary")
			_box_collision(Vector3(side*35.9,.7,z),Vector3(5.4,1.4,13.0))
		# Conduit follows the exterior bank, not the cross courts.
		for z in [-27.0,-4.0,18.0]:
			_box(Vector3(side*26,3.8,z),Vector3(.95,7.6,.95),"dark",true)
		_beam(Vector3(side*26,7.3,-34),Vector3(side*26,7.3,33),.78,"body","cylinder")
		_beam(Vector3(side*24.5,8.45,-34),Vector3(side*24.5,8.45,33),.42,"trim","cylinder")
	# Massive slanted ore exchange furnace at the north end.
	_gate_base("CINDER EXCHANGE", "warm", 12.0, 13.0, -33.5)
	_column(Vector3(0,5.4,-35.8),10.0,10.8,"inset",true)
	_include("tapered",Vector3(0,12.8,-35.8),Vector3(10,3.0,10),"body")
	_include("ring",Vector3(0,8.3,-35.8),Vector3(10.5,2.0,10.5),"warm")
	# Visual-only circular extraction rim replaced by the reforge kiln shutter.
	_column(Vector3(0,15.2,-35.8),4.4,2.8,"body")
	_ring(Vector3(0,16.45,-35.8),4.9,"dark",false)
	_label("KILN  02",Vector3(0,11.2,-30.3),.48,"symbol")
	for x in [-5.8,5.8]:
		_beam(Vector3(x,2.1,-31.2),Vector3(x,8.6,-33.5),.62,"body","cylinder")

func _refinery(base: Vector3, h: float, j: int) -> void:
	_suppress_replaced_visuals=true
	var x = base.x
	var z = base.z
	_column(Vector3(x,.52,z),11,1.04,"dark",true,"octagon")
	_column(Vector3(x,h*.5+.5,z),7.5,h,"body",true)
	_include("tapered",Vector3(x,h+1.6,z),Vector3(7.5,2.2,7.5),"trim")
	_column(Vector3(x,h+3.7,z),2.6,3.3,"dark")
	for y in [2.0,h*.43,h*.75,h+.3]:
		_include("ring",Vector3(x,y,z),Vector3(8.0,1.75,8.0),"dark")
		for k in range(8):
			var a = float(k)*TAU/8.0
			_box(Vector3(x+cos(a)*3.8,y,z+sin(a)*3.8),Vector3(.46,.53,.46),"trim")
	for k in range(6):
		var a = float(k)*TAU/6.0
		var off = Vector3(cos(a)*4.0,0,sin(a)*4.0)
		_beam(base+off+Vector3(0,1.0,0),base+off*.83+Vector3(0,h*.72,0),.39,"trim")
	_box(Vector3(x,2.0,z+4.0),Vector3(3.1,3.0,.42),"inset")
	_box(Vector3(x,2.7,z+4.27),Vector3(2.4,.48,.11),"warm")
	_label("ORE-%d" % (j+1),Vector3(x,3.65,z+4.05),.40,"symbol")
	# A separate pressure vessel with flange and elbow, rather than tower clones.
	var x2: float = x + signf(x)*6.3
	_column(Vector3(x2,3.0,z+2.7),3.4,6.0,"inset",true)
	_include("sphere",Vector3(x2,5.8,z+2.7),Vector3(3.4,2.5,3.4),"body")
	_beam(Vector3(x2,5.6,z+2.7),Vector3(x,5.6,z+2.7),.62,"trim","cylinder")
	_column(Vector3(x2,1.75,z+2.7),3.7,.38,"trim")
	_suppress_replaced_visuals=false

func _frost_garden() -> void:
	for side in [-1,1]:
		for z in [21.5,-15.0]:
			if side > 0 and z > 0:
				_frost_conservatory(side*26.1,z)
			else:
				_greenhouse(side*26.1,z)
		for z in [29,-7,-26]:
			_street_lamp(side*10.25,float(z),4.65,"cool")
		# Cryogenic planted islands; thick hexagonal ceramic rims provide collision.
		for z in [5.0,-25.3]:
			var x = side*25.5
			_column(Vector3(x,.65,z),10.1,1.3,"dark",true,"hexagon")
			_column(Vector3(x,1.25,z),9.25,.2,"light",false,"hexagon")
			for i in range(7):
				var a = float(i)*TAU/7.0
				var p = Vector3(x+cos(a)*2.8,1.43,z+sin(a)*2.8)
				_crystal_tree(p,.78+float(i%3)*.21, i)
		# Cold looping mainline above grows in a different silhouette than refinery.
		_beam(Vector3(side*34,6.3,34),Vector3(side*34,6.3,-35),.44,"trim","cylinder")
		_beam(Vector3(side*33.3,6.7,34),Vector3(side*33.3,6.7,-35),.28,"cool","cylinder")
	# Seed archive dome, radial ribs and a crystalline spire.
	_gate_base("SEED  ARCHIVE", "cool", 13.0, 10.4, -34.0)
	_include("sphere",Vector3(0,5.45,-36.3),Vector3(13.6,11.2,13.6),"inset")
	_box_collision(Vector3(0,4.0,-35.9),Vector3(11.5,8.0,7.4))
	# Visual-only circular extraction rim replaced by the reforge seed capsule.
	for i in range(8):
		var a = TAU*float(i)/8.0
		_beam(Vector3(cos(a)*6.0,2.2,-36.3+sin(a)*6.0),Vector3(cos(a)*3.4,10.1,-36.3+sin(a)*3.4),.38,"light")
	_include("cone",Vector3(0,13.8,-36.3),Vector3(2.15,5.5,2.15),"crystal")
	# The old label was behind the foreground ring, visibly clipped from the
	# normal front view. Mount the visual plaque in front, high above travel.
	_box(Vector3(0,8.3,-29.62),Vector3(4.2,.65,.14),"inset")
	_label("DORMANCY  / 03",Vector3(0,8.3,-29.52),.44,"symbol")

func _greenhouse(cx: float, z: float) -> void:
	_suppress_replaced_visuals=true
	# Open rib greenhouse with opaque raised planters. No misleading glass
	# invisible collisions. The plants are decorative inside the planters.
	_box(Vector3(cx,.54,z),Vector3(12.8,1.08,14.8),"body",true)
	_box(Vector3(cx,1.13,z),Vector3(12.2,.14,14.2),"dark")
	for zz in [-6.5,-2.15,2.15,6.5]:
		_arch(cx,z+zz,5.8,4.7,"trim",.32,false)
		# Vertical posts begin on the raised, colliding planter only.
		for ss in [-1,1]:
			_box(Vector3(cx+ss*5.8,1.2,z+zz),Vector3(.75,.7,.75),"light")
	_beam(Vector3(cx,10.45,z-6.5),Vector3(cx,10.45,z+6.5),.38,"light")
	for xoff in [-4.4,4.4]:
		_beam(Vector3(cx+xoff,8.5,z-6.5),Vector3(cx+xoff,8.5,z+6.5),.23,"light")
	for j in range(5):
		var p = Vector3(cx + (-2.65 if j%2 == 0 else 2.65),1.24,z-5.0+float(j)*2.5)
		_crystal_tree(p, 1.0+float(j%3)*.20,j)
	_box(Vector3(cx,2.2,z+7.3),Vector3(5.5,.75,.25),"dark")
	_label("BIO / %02d" % (1 if cx < 0 else 2),Vector3(cx,2.2,z+7.48),.44,"symbol")
	_box(Vector3(cx,1.46,z+7.3),Vector3(8.4,.14,.22),"cool")
	_suppress_replaced_visuals=false

func _crystal_tree(origin: Vector3, scale_value: float, variant: int) -> void:
	var s = scale_value
	_column(origin+Vector3(0,1.12*s,0),.33*s,2.22*s,"organic",false,"hexagon")
	_include("cone", origin+Vector3(0,2.42*s,0),Vector3(1.26*s,2.5*s,1.26*s),"crystal")
	_include("cone", origin+Vector3(0,3.54*s,0),Vector3(.76*s,1.72*s,.76*s),"crystal_tip")
	for k in range(5):
		var a = float(k)*TAU/5.0+variant*.51
		var direction = Vector3(cos(a),0,sin(a))
		var from = origin+Vector3(0,1.32*s+float(k%2)*.35*s,0)
		var to = origin+direction*1.4*s+Vector3(0,2.73*s+float(k%2)*.3*s,0)
		_beam(from,to,.22*s,"crystal","cylinder")
		var basis = Basis(Quaternion(Vector3.UP, (to-from).normalized())) * Basis.from_scale(Vector3(.68*s,1.40*s,.68*s))
		_record("cone","crystal_tip",Transform3D(basis,to))

func _pressure_deep() -> void:
	for side in [-1,1]:
		for z in [24.0,-17.5]:
			if side > 0 and z > 0:
				_deep_intake(Vector3(side*26.0,0,z))
			else:
				_reservoir(side*26.0,z)
		_pressure_tank(Vector3(side*27,0,3.6),16.8+(2.2 if side > 0 else 0.0),9.4)
		for z in [31,-6,-27]:
			_street_lamp(side*10.1,float(z),4.5,"cool")
		# Twin elevated pressurized pipes and descending conduits.
		_beam(Vector3(side*18,10.5,33),Vector3(side*18,10.5,-35),1.3,"body","cylinder")
		_beam(Vector3(side*19.6,12.0,33),Vector3(side*19.6,12.0,-35),.7,"trim","cylinder")
		for z in [-29,-4,20]:
			_ring(Vector3(side*18,10.5,float(z)),1.62,"trim")
			_box(Vector3(side*18.5,5.0,float(z)),Vector3(1.15,10.0,1.15),"dark",true)
			_box(Vector3(side*18.5,2.15,float(z)),Vector3(.6,.5,1.3),"danger")
	# Pressure sanctum: nested circular pressure seals, massive transfer pipes.
	_gate_base("PRESSURE SANCTUM", "cool", 13.5, 11.8, -34.0)
	_column(Vector3(0,5.9,-35.7),11.8,11.8,"body",true,"octagon")
	# The Deep's relief is a physically sealed pressure bulkhead, not another
	# circular portal. Same blocker and complete visible silhouette.
	_box(Vector3(0,6.1,-29.45),Vector3(8.1,9.2,.48),"dark")
	_deep_seal_panel(Vector3(0,6.1,-28.96))
	for side in [-1,1]:
		_box(Vector3(side*3.57,6.1,-28.90),Vector3(.58,8.6,.38),"trim")
		_box(Vector3(side*2.85,6.1,-28.65),Vector3(.16,7.2,.16),"cool")
		_beam(Vector3(side*3.45,2.2,-28.62),Vector3(side*.72,5.42,-28.62),.66,"burnished")
		_beam(Vector3(side*3.45,9.98,-28.62),Vector3(side*.72,6.78,-28.62),.66,"burnished")
		_box(Vector3(side*1.66,6.1,-28.8),Vector3(.72,1.14,.13),"danger")
	_box(Vector3(0,6.1,-28.50),Vector3(1.35,3.1,.40),"dark")
	for y in [5.02,5.74,6.46,7.18]:
		_box(Vector3(0,y,-28.24),Vector3(.83,.13,.14),"warm")
	_box(Vector3(0,10.35,-28.82),Vector3(7.2,.58,.34),"trim")
	_box(Vector3(0,1.98,-28.82),Vector3(7.2,.58,.34),"trim")
	_label("PRESSURE / SEALED",Vector3(0,8.5,-28.4),.31,"symbol")
	for side in [-1,1]:
		_beam(Vector3(side*8.1,9.2,-32.7),Vector3(side*15.3,9.2,-31.0),1.15,"trim","cylinder")
		_beam(Vector3(side*8.1,9.2,-32.7),Vector3(side*6.7,6.9,-35.9),1.15,"body","cylinder")
	_label("AIRLOCK / 04",Vector3(0,11.2,-32.45),.43,"symbol")

func _deep_seal_panel(at:Vector3)->void:
	var quad:=QuadMesh.new();quad.size=Vector2(7.2,8.4)
	var panel:=MeshInstance3D.new();panel.name="PressureSealFinish";panel.mesh=quad
	var finish:=StandardMaterial3D.new();finish.resource_name="DeepSeal_Opaque"
	finish.albedo_texture=load("res://assets/environment/finishes/deep_seal_albedo.png")
	finish.albedo_color=Color.WHITE;finish.roughness=.79;finish.metallic=.17
	finish.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	panel.material_override=finish;_deep_seal_material=finish;_visuals.add_child(panel);panel.position=at
	_apply_deep_panel_profile(graphics_profile)

func _apply_deep_panel_profile(profile:String)->void:
	if _deep_seal_material==null:return
	var quality:=profile=="quality"
	_deep_seal_material.albedo_texture=load("res://assets/environment/finishes/deep_seal_mobile.png" if profile=="performance" else "res://assets/environment/finishes/deep_seal_albedo.png")
	_deep_seal_material.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL # The pressure seal is a sparse 7.2×8.4m quad; the signal lamp must illuminate its interior.
	_deep_seal_material.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if profile=="performance" else BaseMaterial3D.SPECULAR_SCHLICK_GGX
	_deep_seal_material.normal_enabled=quality
	_deep_seal_material.normal_texture=load("res://assets/environment/finishes/deep_seal_normal.png") if quality else null
	_deep_seal_material.normal_scale=.45
	_deep_seal_material.roughness_texture=load("res://assets/environment/finishes/deep_seal_rough.png") if quality else null
	_deep_seal_material.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED

func _pressure_tank(base: Vector3, h: float, diameter: float) -> void:
	_suppress_replaced_visuals=true
	_column(base+Vector3(0,.55,0),diameter+1.5,1.1,"dark",true,"octagon")
	_column(base+Vector3(0,h*.5+.55,0),diameter,h,"body",true)
	_include("sphere",base+Vector3(0,h+.55,0),Vector3(diameter,diameter*.45,diameter),"trim")
	for y in [1.3,h*.38,h*.68,h+.3]:
		_include("ring",base+Vector3(0,y,0),Vector3(diameter+.6,1.1,diameter+.6),"dark")
		_include("ring",base+Vector3(0,y+.32,0),Vector3(diameter+.4,.65,diameter+.4),"cool")
	for i in range(4):
		var a = float(i)*TAU/4+PI*.25
		var pos = base + Vector3(cos(a)*(diameter*.45),h*.45,sin(a)*(diameter*.45))
		_box(pos,Vector3(.68,h*.76,.68),"trim")
	_box(base+Vector3(0,2.8,diameter*.51),Vector3(3.4,3.7,.46),"inset")
	_box(base+Vector3(0,3.3,diameter*.51+.3),Vector3(2.2,.46,.1),"danger")
	_label("N2 / SEALED",base+Vector3(0,4.8,diameter*.51+.25),.40,"symbol")
	_suppress_replaced_visuals=false

func _reservoir(cx: float, z: float) -> void:
	# Water is a scenic sealed coolant reservoir with continuous raised collision,
	# not an unimplemented swimming area. The visible rails explain the boundary.
	_box(Vector3(cx,.28,z),Vector3(13.6,.56,14.9),"dark",true)
	_box(Vector3(cx,.65,z),Vector3(11.9,.18,13.3),"water")
	for side in [-1,1]:
		_box(Vector3(cx+side*6.6,.78,z),Vector3(.6,1.56,15.0),"body",true)
		_box(Vector3(cx, .78,z+side*7.2),Vector3(13.6,1.56,.62),"body",true)
		_box(Vector3(cx+side*6.6,1.88,z),Vector3(.18,.18,15.0),"trim")
		_box(Vector3(cx,1.88,z+side*7.2),Vector3(13.6,.18,.18),"trim")
		for k in range(-5,6,3):
			_box(Vector3(cx+side*6.6,1.48,z+float(k)),Vector3(.16,.94,.16),"trim")
			_box(Vector3(cx+float(k),1.48,z+side*7.2),Vector3(.16,.94,.16),"trim")
	for rz in [-3.5,3.5]:
		_column(Vector3(cx,1.05,z+rz),2.5,.62,"inset")
		_include("ring",Vector3(cx,1.4,z+rz),Vector3(2.52,.65,2.52),"cool")
	for j in range(5):
		_box(Vector3(cx,.77,z-5.6+j*2.8),Vector3(11.6,.025,.075),"cool")

func _edge_of_ship() -> void:
	# Real distant planet visible above the observation rail. No collider:
	# intentionally celestial scenery, far beyond the 80m navigation bounds.
	var planet = MeshInstance3D.new()
	planet.name = "FictionalBluePlanet"
	var globe = SphereMesh.new()
	globe.radial_segments = 48
	globe.rings = 24
	globe.radius = 39.0
	globe.height = 78.0
	planet.mesh = globe
	var mat = ShaderMaterial.new()
	mat.shader = ORBIT_PLANET
	planet.material_override = mat
	planet.position = Vector3(44,48,-145)
	planet.rotation_degrees.z = 18.0
	_generated.add_child(planet)
	# Angular solar wings and telescope/service modules around the deck.
	for side in [-1,1]:
		for z in [24.0,4.4,-18.0]:
			if side<0 and z>0 and z<10:
				_observatory_dish(Vector3(side*26,0,z))
			else:
				_solar_bank(Vector3(side*26,0,z),side)
		for z in [30.0,7.0,-20.0]:
			_street_lamp(side*11.6,z,4.0,"cool")
		for z in [-30.5,31.4]:
			_column(Vector3(side*30.5,3.0,z),3.4,6.0,"dark",true,"octagon")
			_include("tapered",Vector3(side*30.5,8.8,z),Vector3(3.3,5.6,3.3),"light")
			_column(Vector3(side*30.5,12.6,z),.53,2.2,"trim")
			_box(Vector3(side*30.5,13.9,z),Vector3(.65,.42,.65),"danger")
	# Orbital observation helm; white ceramic and blue emissive rings.
	_suppress_replaced_visuals=true
	_gate_base("HELM / OBSERVATORY", "cool", 14.4, 12.9, -34.5)
	_box(Vector3(0,3.5,-36.5),Vector3(10.0,7.0,4.4),"dark",true)
	_ring(Vector3(0,6.65,-33.9),11.5,"light")
	_ring(Vector3(0,6.65,-33.58),10.1,"cool")
	_ring(Vector3(0,6.65,-33.35),8.6,"body")
	_ring(Vector3(0,6.65,-33.1),7.0,"inset")
	for side in [-1,1]:
		_beam(Vector3(side*6.9,1.6,-34.0),Vector3(side*10.0,9.0,-34.0),.82,"light")
		_beam(Vector3(side*6.9,1.6,-34.0),Vector3(side*10.0,1.6,-34.0),.55,"trim")
	_suppress_replaced_visuals=false
	_label("NAV  05",Vector3(0,12.0,-32.8),.56,"symbol")

func _solar_bank(base: Vector3, side: int) -> void:
	_suppress_replaced_visuals=true
	var x = base.x
	var z = base.z
	_box(Vector3(x,1.1,z),Vector3(10.4,2.2,8.4),"dark",true)
	_box(Vector3(x,2.37,z),Vector3(10.0,.37,8.0),"light")
	_column(Vector3(x,3.8,z),2.2,2.85,"body")
	_include("octagon",Vector3(x,5.18,z),Vector3(3.2,.55,3.2),"trim")
	# Twin independent tilted planar solar matrices with actual cells and
	# narrow conductor lines, supported above the inaccessible plinth.
	var ang = -0.32 * side
	var rot = Vector3(0,0,ang)
	var basis = Basis.from_euler(rot)
	for branch in [-1,1]:
		var center = Vector3(x+float(branch)*4.1,6.4,z)
		_beam(Vector3(x,5.15,z),center,0.32,"body")
		_box(center,Vector3(7.6,.32,9.5),"trim",false,rot)
		_box(center+basis*Vector3(0,.235,0),Vector3(7.35,.16,9.25),"solar",false,rot)
		for i in range(-2,3):
			for j in range(-3,4):
				var local_pos = Vector3(float(i)*1.38,.345,float(j)*1.27)
				_box(center+basis*local_pos,Vector3(1.30,.07,1.19),"solar",false,rot)
		for i in range(-2,3):
			_box(center+basis*Vector3(float(i)*1.38+.69,.395,0),Vector3(.043,.028,9.0),"solarline",false,rot)
		for j in range(-3,4):
			_box(center+basis*Vector3(0,.395,float(j)*1.27+.635),Vector3(7.1,.028,.042),"solarline",false,rot)
	_box(Vector3(x,1.45,z+4.25),Vector3(3.4,1.0,.18),"inset")
	_box(Vector3(x,1.68,z+4.38),Vector3(1.7,.20,.07),"cool")
	_suppress_replaced_visuals=false
	_label("SUN-6",Vector3(x,2.72,z+4.19),.43,"symbol")

func _salvage_caches(index: int) -> void:
	# Each cache is reachable from a side court, but never occupies the objective,
	# enemy or start positions returned by build_sector. Room behind and around it.
	var places: Array[Vector3] = [
		Vector3(-14,0,27),Vector3(14,0,26),
		Vector3(-18.2,0,16.4),Vector3(18.0,0,8.0),
		Vector3(-18.6,0,-8.0),Vector3(17.0,0,-20.5),
		Vector3(-13.0,0,-29.0),Vector3(13.0,0,-29.0)
	]
	for i in range(places.size()):
		_cache(places[i], i, index)

func _prop_part(parent: Node3D, kind: String, mat: String, pos: Vector3, scale_value: Vector3, rot := Vector3.ZERO, part_name := "") -> void:
	var instance = MeshInstance3D.new()
	if not part_name.is_empty():
		instance.name = part_name
	instance.mesh = _meshes[kind]
	instance.material_override = _materials[mat]
	instance.transform = _xf(pos,scale_value,rot)
	parent.add_child(instance)

func _cache(pos: Vector3, i: int, index: int) -> void:
	var body = StaticBody3D.new()
	body.name = "Salvage_%02d" % (i+1)
	body.collision_layer = ACCESS_LAYER
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = [-.08,.13,.28,-.17][i%4]
	body.set_meta("hp",48 + index*6)
	body.set_meta("max_hp",48 + index*6)
	body.set_meta("salvage",13 + index*3)
	body.set_meta("is_salvage_cache",true)
	body.set_meta("sector",index)
	body.add_to_group("destructible")
	_props.add_child(body)
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(1.55,1.25,1.2)
	collision.shape = shape
	collision.position = Vector3(0,.625,0)
	body.add_child(collision)
	# Salvage containers have an inner casing, gripping ribs, top hatch and
	# hazard marks. Distinct shape from static scenery, no naked placeholder box.
	_prop_part(body,"cube","dark",Vector3(0,.625,0),Vector3(1.55,1.25,1.2))
	_prop_part(body,"cube","body",Vector3(0,.64,0),Vector3(1.38,1.01,1.11))
	_prop_part(body,"cube","trim",Vector3(0,1.226,0),Vector3(1.48,.056,1.12))
	_prop_part(body,"cube","inset",Vector3(0,.69,.605),Vector3(1.12,.73,.065))
	for side in [-1,1]:
		_prop_part(body,"cube","secondary",Vector3(side*.61,.65,0),Vector3(.19,1.13,1.21))
		_prop_part(body,"cube","trim",Vector3(side*.36,1.255,0),Vector3(.14,.04,1.04))
	_prop_part(body,"cube","warm",Vector3(0,.88,.652),Vector3(.72,.11,.035))
	_prop_part(body,"cube","body",Vector3(0,.41,.658),Vector3(.34,.18,.08))
	for j in range(3):
		_prop_part(body,"cube","symbol",Vector3(-.29+j*.29,.57,.661),Vector3(.10,.23,.022),Vector3(0,0,.49))
	_pack_cache_visuals(body)
	_counts["colliders"] += 1
	_counts["destructibles"] += 1


func _demolition_landmarks(index: int, roof_breached := false) -> void:
	# Signal 12 breaks three actual roof-lock supports. The subsequent story
	# revisits the same district with their scars, not magically rebuilt locks.
	# Other sectors retain their own optional destructibles and rewards.
	if index == 0:
		var lock_sites:Array[Vector3]=[Vector3(3,0,19),Vector3(-17,0,10),Vector3(17,0,-1)]
		for serial in lock_sites.size():
			if roof_breached:_roof_lock_scar(lock_sites[serial],serial)
			else:_support(lock_sites[serial],serial,index,true)
	else:
		for i in range(2):
			var positions = [
				[Vector3(-5.3,0,10.2),Vector3(5.4,0,-13.2)],
				[Vector3(-4.5,0,11.3),Vector3(4.5,0,-12.4)],
				[Vector3(-4.2,0,7.0),Vector3(4.1,0,-10.5)],
				[Vector3(-5.1,0,9.8),Vector3(5.2,0,-10.8)]
			]
			_support(positions[index-1][i],i,index,false)

## Irreversible story consequence, reconstructed from the validated chapter
## checkpoint. The already-destroyed bodies are not respawned for extra reward.
## Flush deck scars represent the sheared sockets (visual-only, deliberately
## walkable like the clear collision space after the actual destruction).
func _roof_lock_scar(pos:Vector3,serial:int)->void:
	var scar=Node3D.new()
	scar.name="SeveredRoofLock_%02d"%(serial+1)
	scar.position=pos
	scar.set_meta("roof_lock_scar",true)
	_visuals.add_child(scar)
	# Use the shared static batching pipeline for shallow exposed base, charred
	# socket, bent trim and four flush attachment plates. No collision layer.
	_include("octagon",pos+Vector3.UP*.012,Vector3(2.12,.024,2.12),"dark")
	_include("ring",pos+Vector3.UP*.030,Vector3(1.67,.07,1.67),"oxide")
	_include("octagon",pos+Vector3.UP*.035,Vector3(1.08,.05,1.08),"inset")
	for k in range(4):
		var a:=float(k)*TAU/4.0+PI*.25
		var off:=Vector3(cos(a),0,sin(a))
		_include("cube",pos+off*.77+Vector3.UP*.043,Vector3(.28,.045,.12),"burnished",Vector3(0,-a,0))
		_include("cube",pos+off*.99+Vector3.UP*.023,Vector3(.08,.018,.34),"danger",Vector3(0,-a,0))
	_counts["roof_lock_scars"]=int(_counts.get("roof_lock_scars",0))+1

func _support(pos: Vector3, serial: int, sector: int, story_support: bool) -> void:
	var body = StaticBody3D.new()
	var family = ["RoofLockSupport","CinderGovernor","CryoConduit","PressureRegulator","ThermalRelay"][sector]
	body.name = "%s_%02d" % [family,serial+1]
	body.position = pos
	body.collision_layer = ACCESS_LAYER
	body.collision_mask = 0
	var h: float = [5.1,4.3,3.9,4.2,4.5][sector]
	var diameter: float = [2.18,2.20,2.1,2.2,2.05][sector]
	body.set_meta("hp",72 if story_support else 65+sector*8)
	body.set_meta("max_hp",72 if story_support else 65+sector*8)
	body.set_meta("salvage",22+sector*3)
	body.set_meta("story_support",story_support)
	body.set_meta("destructible_family",family)
	body.set_meta("demolition_scale",3.1 if story_support else 2.6)
	body.set_meta("collision_height",h)
	body.set_meta("sector",sector)
	body.add_to_group("destructible")
	_props.add_child(body)
	var shape = CylinderShape3D.new()
	shape.radius = diameter*.5
	shape.height = h
	var col = CollisionShape3D.new()
	col.name = "SolidSupport"
	col.position.y = h*.5
	col.shape = shape
	body.add_child(col)
	# Split into actual named mesh parts, so the game's debris system may
	# extract them (do not change the static batched world on destruction).
	_prop_part(body,"octagon","dark",Vector3(0,.22,0),Vector3(diameter,.44,diameter),Vector3.ZERO,"AnchorFoot")
	_prop_part(body,"octagon","trim",Vector3(0,.52,0),Vector3(diameter*.82,.2,diameter*.82),Vector3.ZERO,"BaseFlange")
	if sector == 0:
		_prop_part(body,"octagon","body",Vector3(0,2.58,0),Vector3(1.15,4.0,1.15),Vector3.ZERO,"MainLoadColumn")
		_prop_part(body,"cylinder","inset",Vector3(0,2.9,0),Vector3(1.4,1.75,1.4),Vector3.ZERO,"MagneticJacket")
		for k in range(4):
			var a = float(k)*TAU/4.0 + PI*.25
			var local = Vector3(cos(a),0,sin(a))
			_prop_beam(body,local*.84+Vector3(0,.57,0),local*.46+Vector3(0,h-.65,0),.22,"trim","LoadBrace_%d"%k)
			_prop_part(body,"cube","warm",local*.66+Vector3(0,2.75,0),Vector3(.18,1.28,.18),Vector3(0,-a,0),"LockStatus_%d"%k)
		_prop_part(body,"octagon","dark",Vector3(0,h-.36,0),Vector3(diameter,.55,diameter),Vector3.ZERO,"Crown")
		_prop_part(body,"ring","warm",Vector3(0,h-.17,0),Vector3(1.83,.64,1.83),Vector3.ZERO,"CrownEnergyRing")
	elif sector == 1:
		_prop_part(body,"cylinder","body",Vector3(0,1.85,0),Vector3(1.65,2.7,1.65),Vector3.ZERO,"CinderPressureCore")
		for y in [1.1,2.2,3.0]:
			_prop_part(body,"ring","trim",Vector3(0,y,0),Vector3(1.93,.8,1.93),Vector3.ZERO,"CoolingRing")
		_prop_part(body,"tapered","dark",Vector3(0,3.43,0),Vector3(1.72,1.1,1.72),Vector3.ZERO,"PressureHat")
		_prop_part(body,"cylinder","warm",Vector3(0,4.05,0),Vector3(.78,.45,.78),Vector3.ZERO,"CinderCore")
		for side in [-1,1]:
			_prop_beam(body,Vector3(side*.83,.8,0),Vector3(side*.83,3.0,0),.26,"inset","Pipe_%d"%side)
	elif sector == 2:
		_prop_part(body,"hexagon","inset",Vector3(0,1.63,0),Vector3(1.53,2.05,1.53),Vector3.ZERO,"CryoBuffer")
		_prop_part(body,"cone","crystal",Vector3(0,2.72,0),Vector3(1.12,2.17,1.12),Vector3.ZERO,"FrozenCore")
		_prop_part(body,"cone","crystal_tip",Vector3(0,3.23,0),Vector3(.61,1.30,.61),Vector3.ZERO,"CrystalCrown")
		for k in range(3):
			var a = float(k)*TAU/3.0
			var off = Vector3(cos(a),0,sin(a))
			_prop_beam(body,off*.80+Vector3(0,.68,0),off*.71+Vector3(0,2.3,0),.25,"trim","CryoClamp%d"%k)
		_prop_part(body,"ring","cool",Vector3(0,1.95,0),Vector3(1.72,.8,1.72),Vector3.ZERO,"CryoSeal")
	elif sector == 3:
		_prop_part(body,"octagon","body",Vector3(0,1.96,0),Vector3(1.68,2.72,1.68),Vector3.ZERO,"PressureBody")
		_prop_part(body,"sphere","trim",Vector3(0,3.32,0),Vector3(1.51,1.22,1.51),Vector3.ZERO,"UpperVessel")
		_prop_part(body,"cylinder","dark",Vector3(0,3.84,0),Vector3(.65,.64,.65),Vector3.ZERO,"ReliefValve")
		_prop_part(body,"ring","danger",Vector3(0,2.0,0),Vector3(1.60,1.6,1.60),Vector3(PI*.5,0,0),"PressureDial")
		_prop_part(body,"cube","cool",Vector3(0,1.85,.88),Vector3(.93,.18,.08),Vector3.ZERO,"Gauge")
	else:
		_prop_part(body,"octagon","light",Vector3(0,1.85,0),Vector3(1.4,2.64,1.4),Vector3.ZERO,"CeramicHousing")
		_prop_part(body,"octagon","body",Vector3(0,3.33,0),Vector3(1.68,.49,1.68),Vector3.ZERO,"ThermalCollar")
		_prop_part(body,"cylinder","cool",Vector3(0,3.92,0),Vector3(.78,.82,.78),Vector3.ZERO,"CoolantCore")
		_prop_part(body,"tapered","trim",Vector3(0,4.29,0),Vector3(1.26,.36,1.26),Vector3.ZERO,"RelayCrown")
		for k in range(4):
			var a = float(k)*TAU/4.0
			var off = Vector3(cos(a),0,sin(a))
			_prop_part(body,"cube","solar",off*.73+Vector3(0,1.83,0),Vector3(.45,1.75,.20),Vector3(0,PI*.5-a,0),"Radiator%d"%k)
	var label = Label3D.new()
	label.font=preload("res://assets/ui/fonts/world_latin.tres")
	label.name = "Identification"
	label.position = Vector3(0,1.45,diameter*.51)
	label.text = "LOCK %02d" % (serial+1) if story_support else "R-%02d" % (serial+1)
	label.pixel_size = .45/60.0
	label.set_meta("sign_size_m",.45)
	label.font_size = 60
	label.outline_size = 8
	label.modulate = Color("#ffe3a2")
	label.double_sided = false
	WorldSigns.register(label);WorldSigns.apply(label,world_language)
	body.add_child(label)
	_counts["destructibles"] += 1
	_counts["colliders"] += 1
	_counts["labels"] += 1

func _prop_beam(body: Node3D, a: Vector3, b: Vector3, width: float, mat: String, part_name: String) -> void:
	var node = MeshInstance3D.new()
	node.name = part_name
	node.mesh = _meshes["cube"]
	node.material_override = _materials[mat]
	var d = b-a
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(width,d.length(),width)),(a+b)*.5)
	body.add_child(node)


## The huge ship roof is represented by opaque overhead metal plates, not a skybox
## named "roof". A central shutter can reveal a real sky slit after the supports.
## Distant roof plates do not cast shadows, because the directional key
## represents the ship's large internal lighting installation under the roof.
func _roof_part(parent: Node3D, name_: String, pos: Vector3, size: Vector3, mat: String, rotation_ := Vector3.ZERO) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	n.name = name_
	n.mesh = _meshes["cube"]
	n.material_override = _materials[mat]
	n.transform = _xf(pos,size,rotation_)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func _ship_canopy(index: int) -> void:
	if index == 4:
		return
	var roof = Node3D.new()
	roof.name = "OverheadHull"
	_generated.add_child(roof)
	var h: float = [25.2,27.4,23.0,19.5][index]
	var central_gap: float = [14.0,12.0,11.0,10.0][index]
	for side in [-1,1]:
		var width = 40.0-central_gap*.5
		var center = side*(central_gap*.5+width*.5)
		for j in range(5):
			var z = -32.0+j*16.0
			var tilt: float = (-.08 if side<0 else .08) if index==2 else 0.0
			_roof_part(roof,"HullBay_%d_%d"%[side,j],Vector3(center,h+float(j%2)*.21,z),
				Vector3(width,.65,15.65),"roof",Vector3(0,0,tilt))
			_roof_part(roof,"TravelRail_%d_%d"%[side,j],Vector3(side*(central_gap*.5+1.3),h-.58,z),
				Vector3(2.0,.68,15.8),"dark")
			_roof_part(roof,"CeilingStrip_%d_%d"%[side,j],Vector3(side*(central_gap*.5+.55),h-.96,z),
				Vector3(.22,.12,12.2),"warm" if index<2 else "cool")
	# Sliding central plates are separate visible pieces. Each side stacks over
	# the adjacent bay when opened. They never affect the walking collision.
	for side in [-1,1]:
		var shutter = Node3D.new()
		shutter.name = "SkyShutterLeft" if side<0 else "SkyShutterRight"
		shutter.position.x = side*central_gap*.25
		shutter.set_meta("closed_x",shutter.position.x)
		shutter.set_meta("side",side)
		shutter.set_meta("travel",central_gap*.42)
		roof.add_child(shutter)
		_roof_shutters.append(shutter)
		for j in range(5):
			var z = -32.0+j*16.0
			_roof_part(shutter,"ShutterPlate_%d"%j,Vector3(0,h-.55,z),
				Vector3(central_gap*.5-.08,.58,15.78),"inset")
			_roof_part(shutter,"UndersideRib_%d"%j,Vector3(0,h-.92,z+6.2),
				Vector3(central_gap*.5,.30,.85),"trim")
			_roof_part(shutter,"AmberPanel_%d"%j,Vector3(side*.9,h-1.10,z),
				Vector3(1.28,.12,5.6),"warm" if index<2 else "cool")
	# Suspended load-transfer frames, lower than the hull proper, give the
	# corridor near the hero a huge but legible industrial enclosure.
	for z in [-25.0,-5.0,15.0,31.0]:
		var lower: float = [14.0,18.4,14.7,13.8][index]
		if index==3:
			# Angular pressure ribs create a curved reinforced tunnel silhouette.
			# High overhead and non-colliding, same physical world footprint.
			var points:=[Vector3(-20,h-1.2,z),Vector3(-15,11.6,z),Vector3(-10,12.8,z),Vector3(-5,15.0,z),Vector3(0,16.0,z),Vector3(5,15.0,z),Vector3(10,12.8,z),Vector3(15,11.6,z),Vector3(20,h-1.2,z)]
			for k in range(points.size()-1):
				_beam(points[k],points[k+1],.86,"dark","cube",1.30)
				if k in [1,2,5,6]:
					_beam(points[k]+Vector3(0,-.35,.62),points[k+1]+Vector3(0,-.35,.62),.19,"trim","cube",.20)
			for x in [-4.5,4.5]:
				_box(Vector3(x,14.55,z),Vector3(2.8,.24,.72),"cool")
			continue
		for side in [-1,1]:
			_beam(Vector3(side*20,h-1.1,z), Vector3(side*10.5,lower,z), .58,"roof")
			_beam(Vector3(side*20,h-1.5,z), Vector3(side*11,lower-.65,z),.31,"oxide")
		_beam(Vector3(-11,lower,z),Vector3(11,lower,z),.95,"dark")
		_beam(Vector3(-11,lower-.52,z),Vector3(11,lower-.52,z),.34,"trim")
		for x in [-5.4,0,5.4]:
			_box(Vector3(x,lower-.7,z),Vector3(3.4,.24,.7),"warm" if index<2 else "cool")

## Story can call this after the three lock supports have fallen.
func set_roof_open(open: bool, animate := false) -> void:
	if _sector!=0 or not is_instance_valid(_generated):
		return
	if _roof_tween!=null and _roof_tween.is_valid():
		_roof_tween.kill()
	if animate:
		_roof_tween=create_tween().set_parallel(true)
	for n in _roof_shutters:
		var shift = float(n.get_meta("side"))*float(n.get_meta("travel")) if open else 0.0
		var destination = float(n.get_meta("closed_x"))+shift
		if animate:
			_roof_tween.tween_property(n,"position:x",destination,1.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		else:
			n.position.x = destination
	if open and is_instance_valid(_sector_environment):
		var sky:Sky=REFORGE_ART.open_roof_sky(graphics_profile)
		if not sky:
			# Defensive fallback: story reveal still works if an imported asset is missing.
			sky=Sky.new()
			var sm=ShaderMaterial.new()
			sm.shader=ORBIT_SKY
			sm.set_shader_parameter("horizon",Vector3(.021,.032,.065))
			sm.set_shader_parameter("zenith",Vector3(.002,.007,.021))
			sm.set_shader_parameter("focal_star_strength",1.7)
			sky.sky_material=sm
		_sector_environment.sky=sky
		_sector_environment.fog_sky_affect=0.0
	elif is_instance_valid(_sector_environment) and _closed_sky != null:
		_sector_environment.sky = _closed_sky
		_sector_environment.fog_sky_affect=_closed_fog_sky_affect

func _route_markings(index: int) -> void:
	# Inlaid rather than colliding; distinct routes and surface affordances.
	match index:
		0:
			for z in [25.8,5.4,-15.0]:
				for side in [-1,1]:
					for j in range(4):
						_box(Vector3(side*(8.05+j*.68),.024,z),Vector3(.38,.028,2.20),"oxide",false,Vector3(0,0.64*side,0))
			for p in [Vector3(3,.038,19),Vector3(-17,.038,10),Vector3(17,.038,-1)]:
				_include("ring",p,Vector3(3.52,.06,3.52),"burnished")
				# Two interruptions and side brackets point toward the real support.
				for side in [-1,1]:
					_box(p+Vector3(side*1.95,0,0),Vector3(.26,.025,.95),"danger")
			# Recessed tracks visual: long metal edges, accent grooves, not rails
			# protruding into player motion.
			for x in [-1.9,1.9]:
				_box(Vector3(x,.013,0),Vector3(.065,.026,71),"body")
				for z in range(-30,31,6):
					_box(Vector3(x,.022,float(z)),Vector3(.20,.035,.46),"trim")
		1:
			for side in [-1,1]:
				for x in [5.3,6.1]:
					_box(Vector3(side*x,.012,0),Vector3(.12,.022,69),"trim")
				for z in range(-31,32,4):
					_box(Vector3(side*5.7,.022,float(z)),Vector3(1.05,.035,.19),"secondary")
		2:
			for z in [-24,-10,4,18,29]:
				_include("ring",Vector3(0,.03,float(z)),Vector3(3.15,.055,3.15),"cool")
				_box(Vector3(0,.035,float(z)),Vector3(.14,.032,2.5),"light")
		3:
			for z in range(-32,33,3):
				for side in [-1,1]:
					_box(Vector3(side*5.0,.026,float(z)),Vector3(2.6,.035,.075),"trim")
					_box(Vector3(side*3.4,.025,float(z)),Vector3(.12,.032,.35),"cool")
		4:
			for z in [-23.0,0.0,23.0]:
				for side in [-1,1]:
					_box(Vector3(side*2.4,.029,z),Vector3(.12,.030,4.2),"symbol")
					_box(Vector3(side*1.95,.029,z-2.1),Vector3(1.0,.030,.12),"symbol")
					_box(Vector3(side*1.95,.029,z+2.1),Vector3(1.0,.030,.12),"symbol")

func _city_foundry(base: Vector3, h: float, variant: int) -> void:
	# Opposing foundries are different installations: a low double casting
	# furnace near arrival and a tall triple pressure-column stack mid-sector.
	var x = base.x
	var z = base.z
	var sgn = signf(x)
	_box(Vector3(x,1.18,z),Vector3(13.0,2.36,12),"dark",true)
	_box(Vector3(x,2.42,z),Vector3(12.6,.18,11.6),"oxide")
	var count = 2 if variant==0 else 3
	for i in range(count):
		var p = Vector3(x+float(i-(count-1)*.5)*3.75,0,z-1.2+float(i%2)*1.65)
		var th = h*(.67+float(i%2)*.24)
		var d = 5.0 if variant==0 else 4.0
		_column(p+Vector3(0,2.5+th*.5,0),d,th,"inset",true)
		_include("tapered",p+Vector3(0,3.45+th,0),Vector3(d,1.9,d),"oxide")
		_column(p+Vector3(0,5.1+th,0),d*.39,2.1,"dark")
		_include("ring",p+Vector3(0,3.0,0),Vector3(d*1.06,1.5,d*1.06),"trim")
		_include("ring",p+Vector3(0,2.7+th*.60,0),Vector3(d*1.1,1.5,d*1.1),"burnished")
		for k in range(4):
			var a = TAU*float(k)/4.0+PI*.25
			var off = Vector3(cos(a),0,sin(a))*d*.47
			_beam(p+off+Vector3(0,3.1,0),p+off*.94+Vector3(0,th*.8+2.6,0),.30,"trim")
		_box(p+Vector3(0,4.8,d*.53),Vector3(d*.58,1.65,.18),"dark")
		_box(p+Vector3(0,4.95,d*.55),Vector3(d*.42,.54,.08),"warm")
		_beam(p+Vector3(0,th+1.4,0),Vector3(x-sgn*5.2,th+1.4,z+2.8),.52,"oxide","cylinder")
	# Foundry front casting mouth and angled load support.
	_box(Vector3(x,3.1,z+5.6),Vector3(7.6,4.25,2.1),"body",true)
	_box(Vector3(x,3.3,z+6.72),Vector3(6.5,3.0,.22),"dark")
	_box(Vector3(x,3.64,z+6.86),Vector3(5.45,1.26,.1),"warm")
	for j in range(5):
		_box(Vector3(x-2.35+j*1.17,3.64,z+6.98),Vector3(.18,1.45,.17),"trim")
	_arch(x,z+6.9,4.65,3.8,"oxide",.42,false)
	_label("CAST / %02d"%(variant+1),Vector3(x,5.65,z+7.05),.46,"symbol")
	_animated_fan(Vector3(x,8.0,z+6.80),3.0,.32 if variant==0 else -.51,"burnished")
	# Cross-venting crowned manifold and segmented pipe run.
	_beam(Vector3(x-5.3,h*.64+2.85,z+2.6),Vector3(x+5.3,h*.64+2.85,z+2.6),.82,"burnished","cylinder")
	for j in range(3):
		_ring(Vector3(x-3.6+float(j)*3.6,h*.64+2.85,z+2.6),1.10,"dark",true,PI*.5)
	_beam(Vector3(x-sgn*5.7,3.0,z+4.8),Vector3(x-sgn*6.3,h*.63,z+1.0),.52,"body")
	_box(Vector3(x-sgn*6.1,2.1,z+4.8),Vector3(.81,2.2,1.26),"dark",true)

func _city_archive(base: Vector3, h: float, side: int) -> void:
	# Armored staggered archive. Broad sloped fins and uneven levels, horizontal
	# observation bands instead of the repeated apartment window grid.
	var x = base.x
	var z = base.z
	_box(Vector3(x,1.45,z),Vector3(13,2.9,13),"dark",true)
	for i in range(3):
		var width = 11.5-float(i)*1.6
		var height = h*.27 if i<2 else h*.28
		var level = 2.9+float(i)*h*.27
		var center = Vector3(x+float(side*i)*.48,level+height*.5,z-float(i)*.76)
		_box(center,Vector3(width,height,width*.88),"body",true)
		_box(center+Vector3(0,height*.5-.17,0),Vector3(width+.63,.35,width*.88+.63),"oxide")
		var front = center.z + width*.44+.05
		_box(Vector3(center.x,center.y+.17,front),Vector3(width*.73,height*.34,.18),"windowdark")
		_box(Vector3(center.x,center.y+.23,front+.10),Vector3(width*.67,height*.21,.09),"secondary")
		for k in range(4):
			var xx = center.x-width*.36+width*.24*float(k)
			_box(Vector3(xx,center.y+.18,front+.22),Vector3(.24,height*.38,.28),"trim")
		_box(Vector3(center.x-side*(width*.5+.13),center.y,center.z),Vector3(.31,height*.7,width*.73),"dark")
		for j in [-1,1]:
			_box(Vector3(center.x+float(j)*width*.45,center.y,front+.27),Vector3(.45,height*.90,.62),"trim")
	# Outer tapered armor ribs and narrow bright entrance.
	for sgn in [-1,1]:
		_beam(Vector3(x+sgn*5.8,1.0,z+5.6),Vector3(x+sgn*3.5,h*.84,z+3.7),.84,"oxide")
		_beam(Vector3(x+sgn*5.8,1.0,z+5.91),Vector3(x+sgn*3.5,h*.84,z+4.01),.19,"burnished")
	_box(Vector3(x,1.44,z+6.62),Vector3(5.7,2.7,.22),"windowdark")
	_box(Vector3(x,2.68,z+6.76),Vector3(4.7,.15,.16),"cool")
	_label("ARCHIVE / A" if side<0 else "MEMORY / C",Vector3(x,3.35,z+6.75),.46,"symbol")
	_include("tapered",Vector3(x+side*.7,h+1.05,z-1.8),Vector3(3.9,2.15,3.9),"dark")
	_column(Vector3(x+side*.7,h+2.6,z-1.8),.32,2.0,"trim")
	_box(Vector3(x+side*.7,h+3.7,z-1.8),Vector3(.53,.34,.53),"cool")

func _city_habitat(base: Vector3) -> void:
	# Nora's neighborhood: modular stacked rooms, an elevated landing and
	# genuinely different stepped silhouette from the foundry on the left.
	var x = base.x
	var z = base.z
	_box(Vector3(x,1.25,z),Vector3(13.2,2.5,12.8),"dark",true)
	var units = [
		[Vector3(x,4.6,z),Vector3(11.5,4.0,10.2)],
		[Vector3(x+2.1,8.8,z-.9),Vector3(7.4,4.25,9.5)],
		[Vector3(x-2.3,8.4,z+1.1),Vector3(5.1,3.4,7.9)],
		[Vector3(x+1.35,12.25,z-1.5),Vector3(6.2,2.75,6.8)]
	]
	for j in range(units.size()):
		var p: Vector3 = units[j][0]
		var size: Vector3 = units[j][1]
		_box(p,size,"body",true)
		_box(p+Vector3(0,size.y*.5,0),Vector3(size.x+.45,.32,size.z+.38),"oxide")
		_box(p+Vector3(0,.1,size.z*.5+.1),Vector3(size.x*.78,size.y*.55,.23),"dark")
		for i in range(3):
			var wx = -size.x*.28+float(i)*size.x*.28
			_box(p+Vector3(wx,.17,size.z*.5+.24),Vector3(size.x*.18,size.y*.31,.10),"warm" if (i+j)%3!=1 else "secondary")
			_box(p+Vector3(wx,-.42,size.z*.5+.30),Vector3(size.x*.22,.16,.34),"trim")
	# Side landing, service strips and rail.
	_box(Vector3(x-4.8,6.9,z-2.1),Vector3(4.6,.36,9.0),"burnished")
	_beam(Vector3(x-7.0,7.2,z-6.6),Vector3(x-7.0,7.2,z+2.4),.15,"trim")
	_beam(Vector3(x-7.0,8.2,z-6.6),Vector3(x-7.0,8.2,z+2.4),.14,"trim")
	for j in range(4):
		var zz=z-6.6+float(j)*3.0
		_beam(Vector3(x-7.0,7.0,zz),Vector3(x-7.0,8.2,zz),.13,"trim")
		_beam(Vector3(x-4.9,1.5,zz),Vector3(x-4.9,6.7,zz),.30,"dark")
	_box(Vector3(x,1.75,z+6.58),Vector3(6.5,2.8,.23),"windowdark")
	_box(Vector3(x-1.4,2.0,z+6.74),Vector3(2.6,.9,.11),"warm")
	_box(Vector3(x+1.4,2.0,z+6.74),Vector3(2.6,.9,.11),"secondary")
	_label("RESIDENCE / N",Vector3(x,3.45,z+6.7),.44,"symbol")
	for j in range(3):
		var dx = float(j-1)*1.8
		_beam(Vector3(x+dx,14.0,z-2.0),Vector3(x+dx+.6,15.9,z-2.0),.21,"trim")
		_box(Vector3(x+dx+.6,15.96,z-2.0),Vector3(.9,.15,.55),"cool")

func _city_crane(base: Vector3, h: float, side: int) -> void:
	# Interrupted old salvage crane creates a monumental non-building silhouette.
	var x=base.x
	var z=base.z
	_box(Vector3(x,1.25,z),Vector3(13,2.5,12),"dark",true)
	for sx in [-1,1]:
		for sz in [-1,1]:
			var a=Vector3(x+sx*4.4,2.5,z+sz*4.4)
			var b=Vector3(x+sx*2.45,h,z+sz*2.25)
			_beam(a,b,1.0,"body")
			_beam(a+Vector3(.3,0,0),b+Vector3(.3,0,0),.24,"oxide")
	_box(Vector3(x,3.8,z),Vector3(9.5,2.6,8.7),"inset",true)
	for y in [6.2,10.2,14.2]:
		_box(Vector3(x,y,z),Vector3(10.6,.42,1.0),"trim")
		_beam(Vector3(x-3.5,y-2.6,z+4.1),Vector3(x+3.5,y+1.2,z+3.4),.44,"oxide")
		_beam(Vector3(x+3.5,y-2.6,z+4.1),Vector3(x-3.5,y+1.2,z+3.4),.44,"body")
	_include("octagon",Vector3(x,h+.45,z),Vector3(5.7,1.2,5.7),"dark")
	# Long broken girder reaches inward high above the playable avenue.
	var boom_tip=Vector3(x-side*13.0,h+3.7,z-1.0)
	var boom_root=Vector3(x,h+1.2,z)
	_beam(boom_root,boom_tip,.72,"oxide")
	_beam(boom_root+Vector3(0,-1.15,0),boom_tip+Vector3(0,-1.15,0),.44,"trim")
	for i in range(5):
		var f=float(i)/5.0
		_beam(boom_root.lerp(boom_tip,f), (boom_root+Vector3(0,-1.15,0)).lerp(boom_tip+Vector3(0,-1.15,0),minf(1.0,f+.18)),.29,"body")
	_beam(boom_tip,boom_tip-Vector3(0,6.0,0),.16,"trim","cylinder")
	_ring(boom_tip-Vector3(0,6.7,0),1.38,"danger")
	_box(Vector3(x,2.2,z+6.15),Vector3(6,.63,.2),"oxide")
	_label("SALVAGE / 07",Vector3(x,2.26,z+6.28),.43,"symbol")


func _visual_shaft(pos: Vector3, height: float, diameter: float, tint: Color, intensity: float) -> void:
	var shaft = MeshInstance3D.new()
	shaft.name = "AtmosphereShaft"
	var cone = CylinderMesh.new()
	cone.radial_segments = 18
	cone.rings = 1
	cone.top_radius = .24
	cone.bottom_radius = diameter*.5
	cone.height = height
	cone.cap_top = false
	cone.cap_bottom = false
	shaft.mesh = cone
	shaft.position = pos
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = ShaderMaterial.new()
	mat.shader = HULL_SHAFT
	mat.set_shader_parameter("light_tint",tint)
	mat.set_shader_parameter("strength",intensity)
	shaft.material_override = mat
	_visuals.add_child(shaft)

func _parabolic_mesh() -> ArrayMesh:
	# Concave, open 24-segment reflector with a true parabolic cross section.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings = 6
	var seg = 24
	for r in range(rings):
		for k in range(seg):
			var a = TAU*float(k)/float(seg)
			var b = TAU*float(k+1)/float(seg)
			var low = float(r)/float(rings)*.5
			var hi = float(r+1)/float(rings)*.5
			var p = _dish_point(low,a)
			var q = _dish_point(hi,a)
			var e = _dish_point(hi,b)
			var f = _dish_point(low,b)
			_dish_vertex(st,p); _dish_vertex(st,q); _dish_vertex(st,e)
			if r>0:
				_dish_vertex(st,p); _dish_vertex(st,e); _dish_vertex(st,f)
	return st.commit()

func _dish_point(radius: float, a: float) -> Vector3:
	return Vector3(cos(a)*radius,.95*radius*radius,sin(a)*radius)

func _dish_vertex(st: SurfaceTool, pos: Vector3) -> void:
	st.set_normal(Vector3(-1.9*pos.x,1.0,-1.9*pos.z).normalized())
	st.set_uv(Vector2(pos.x+.5,pos.z+.5))
	st.add_vertex(pos)

func _rust_excavator(base: Vector3) -> void:
	# A rail-mounted ore extractor with asymmetrical boom and scoop, not a
	# second series of faceless towers. The base/cabin occupies a solid podium.
	var x=base.x
	var z=base.z
	_box(Vector3(x,.86,z),Vector3(13.8,1.72,12.8),"dark",true)
	for side in [-1,1]:
		var sx = x+float(side)*4.8
		_box(Vector3(sx,1.2,z),Vector3(2.75,1.85,12.0),"inset")
		for k in range(6):
			_column(Vector3(sx,1.12,z-4.85+float(k)*1.95),1.42,1.65,"oxide")
	_box(Vector3(x,2.6,z),Vector3(9.8,1.7,7.8),"body",true)
	_include("octagon",Vector3(x,3.7,z),Vector3(7.4,.66,7.4),"burnished")
	_box(Vector3(x,5.65,z-1.2),Vector3(5.6,3.5,5.7),"body",true)
	_box(Vector3(x,6.18,z+1.76),Vector3(4.85,1.74,.23),"windowdark")
	_box(Vector3(x,6.83,z+1.88),Vector3(4.4,.16,.10),"warm")
	# Boom arcs upward and inward but remains above shoulder height in the
	# walkable bank; no invisible obstruction under it.
	var a=Vector3(x+1.6,6.2,z)
	var b=Vector3(x+7.0,12.0,z-3.4)
	var c=Vector3(x+10.4,8.2,z-6.5)
	_beam(a,b,1.7,"oxide");_beam(b,c,1.22,"body")
	_beam(a+Vector3(0,.63,0),b+Vector3(0,.63,0),.38,"burnished")
	_beam(a+Vector3(-1.3,-1,0),b+Vector3(-.7,-1.5,0),.47,"trim","cylinder")
	_beam(b+Vector3(0,-1.05,0),c+Vector3(0,.5,0),.45,"trim","cylinder")
	_include("cube",c+Vector3(.7,-1.0,-.25),Vector3(3.1,2.5,3.0),"inset",Vector3(.32,0,-.50))
	for k in range(4):
		_beam(c+Vector3(-.3+float(k)*.75,-1.5,.8),c+Vector3(.5+float(k)*.75,-2.1,1.2),.32,"burnished")
	_label("ORE EXTRACTOR",Vector3(x,7.85,z+1.8),.48,"symbol")
	_animated_fan(Vector3(x,4.6,z+2.05),1.65,.82,"warm")

func _frost_conservatory(cx: float,z: float) -> void:
	_suppress_replaced_visuals=true
	# Radial botanical archive; open rib dome and giant gem-tree. The entire
	# shallow ceramic basin is solid, so decorative shards are not walk-through.
	_column(Vector3(cx,.62,z),13.7,1.24,"dark",true,"hexagon")
	_column(Vector3(cx,1.27,z),12.65,.23,"light",false,"hexagon")
	for j in range(6):
		var a = TAU*float(j)/6.0
		var off=Vector3(cos(a)*5.3,0,sin(a)*5.3)
		_box(Vector3(cx+off.x,2.5,z+off.z),Vector3(.55,2.5,.55),"trim")
		for k in range(5):
			var t0=float(k)/5.0
			var t1=float(k+1)/5.0
			var a0=Vector3(cx+off.x*(1.0-t0),3.7+sin(t0*PI*.5)*6.7,z+off.z*(1.0-t0))
			var a1=Vector3(cx+off.x*(1.0-t1),3.7+sin(t1*PI*.5)*6.7,z+off.z*(1.0-t1))
			_beam(a0,a1,.38,"light")
		_crystal_tree(Vector3(cx+off.x*.73,1.41,z+off.z*.73),.82,j)
	_ring(Vector3(cx,5.8,z),10.6,"trim",false)
	_include("octagon",Vector3(cx,2.9,z),Vector3(1.4,3.1,1.4),"organic")
	_include("sphere",Vector3(cx,6.1,z),Vector3(5.5,5.8,5.5),"crystal")
	_include("cone",Vector3(cx,9.1,z),Vector3(2.8,3.65,2.8),"crystal_tip")
	for j in range(9):
		var a=TAU*float(j)/9.0
		var off=Vector3(cos(a),0,sin(a))
		_beam(Vector3(cx,3.5,z),Vector3(cx+off.x*2.65,6.3+float(j%2)*.75,z+off.z*2.65),.45,"trim")
	_label("SEED VAULT / N",Vector3(cx,2.2,z+6.9),.42,"symbol")
	_suppress_replaced_visuals=false

func _deep_intake(base: Vector3) -> void:
	# Offset turbine and filter shed across a sealed coolant trough, industrial
	# silhouette distinct from circular pressure tanks and other reservoirs.
	var x=base.x
	var z=base.z
	_box(Vector3(x,.54,z),Vector3(13.6,1.08,14.9),"dark",true)
	_box(Vector3(x,.99,z),Vector3(12.8,.15,13.8),"water")
	_box(Vector3(x-2.5,4.2,z-1),Vector3(6.1,6.25,10.9),"body",true)
	_box(Vector3(x-2.5,7.45,z-1),Vector3(6.4,.48,11.3),"trim")
	var center=Vector3(x-2.5,4.4,z+4.6)
	_ring(center,5.3,"dark")
	_ring(center+Vector3(0,0,.32),4.8,"cool")
	_animated_fan(center+Vector3(0,0,.5),4.3,.68,"cool")
	_column(Vector3(x+3.5,3.7,z),3.5,5.2,"inset",true)
	_include("sphere",Vector3(x+3.5,6.19,z),Vector3(3.5,2.95,3.5),"trim")
	_beam(Vector3(x+3.5,6.1,z),Vector3(x-2.5,6.1,z),.67,"oxide","cylinder")
	for side in [-1,1]:
		_box(Vector3(x+side*6.6,1.15,z),Vector3(.45,1.15,15.0),"trim",true)
		_box(Vector3(x,1.15,z+side*7.25),Vector3(13.6,1.15,.45),"trim",true)
		_box(Vector3(x+side*6.6,2.04,z),Vector3(.19,.18,14.8),"cool")
		for i in range(5):
			_box(Vector3(x+side*6.6,1.70,z-6.1+float(i)*3.05),Vector3(.17,1.05,.17),"body")
	_label("INTAKE / PURGE",Vector3(x-2.5,7.9,z+4.8),.42,"symbol")

func _observatory_dish(base: Vector3) -> void:
	var x=base.x
	var z=base.z
	_column(Vector3(x,.9,z),11.8,1.8,"dark",true,"octagon")
	_column(Vector3(x,2.12,z),8.6,.64,"light",true,"octagon")
	_column(Vector3(x,4.1,z),4.6,3.6,"body",true)
	_ring(Vector3(x,4.4,z),5.15,"trim",false)
	for j in range(4):
		var a=TAU*float(j)/4.0+PI*.25
		var p=Vector3(x+cos(a)*3.7,2.1,z+sin(a)*3.7)
		var q=Vector3(x+cos(a)*1.1,6.6,z+sin(a)*1.1)
		_beam(p,q,.57,"trim")
	_include("sphere",Vector3(x,6.6,z),Vector3(2.1,2.1,2.1),"dark")
	var center=Vector3(x,8.0,z)
	var rotation_=Vector3(-.38,0,.53)
	var basis=Basis.from_euler(rotation_)
	_include("dish",center,Vector3(13.6,12.0,13.6),"dish",rotation_)
	_include("thin_ring",center+basis*Vector3(0,.95*12.0*.25,0),Vector3(13.68,13.68,13.68),"trim",rotation_)
	# Eight radial ribs conform to the paraboloid, plus a focused antenna feed
	# on rigid triangulated supports above its concave opening.
	for j in range(8):
		var a=TAU*float(j)/8.0
		for k in range(5):
			var rp=float(k)/5.0*.5
			var rq=float(k+1)/5.0*.5
			var p0=_dish_point(rp,a)*Vector3(13.6,12.0,13.6)
			var p1=_dish_point(rq,a)*Vector3(13.6,12.0,13.6)
			_beam(center+basis*p0,center+basis*p1,.14,"body")
	var focus = center+basis*Vector3(0,5.30,0)
	_include("sphere",focus,Vector3(.79,.79,.79),"cool")
	for j in range(3):
		var a=TAU*float(j)/3.0
		var rp = _dish_point(.43,a)*Vector3(13.6,12.0,13.6)
		_beam(center+basis*rp,focus,.19,"trim")
	_box(Vector3(x,1.45,z+5.94),Vector3(4.6,.90,.19),"inset")
	_box(Vector3(x,1.52,z+6.06),Vector3(2.70,.16,.09),"cool")
	_label("FAR-SIDE ARRAY",Vector3(x,2.65,z+5.8),.42,"symbol")


func _process(delta: float) -> void:
	# A handful of mechanical rotors animate, not thousands of per-prop scripts.
	for item in _rotating_fixtures:
		var rotor: Node3D = item["node"]
		if is_instance_valid(rotor):
			rotor.rotate_z(float(item["speed"])*delta)

func _animated_fan(pos: Vector3, diameter: float, speed: float, trim: String) -> void:
	# Original six-blade axial fan above or inside inaccessible machinery.
	var mount = Node3D.new()
	mount.name = "AxialVent"
	mount.position = pos
	_visuals.add_child(mount)
	_prop_part(mount,"ring","dark",Vector3.ZERO,Vector3(diameter*1.13,diameter*1.13,diameter*1.13),Vector3(PI*.5,0,0),"Stator")
	_prop_part(mount,"thin_ring",trim,Vector3(0,0,.19),Vector3(diameter*1.12,diameter*1.12,diameter*1.12),Vector3(PI*.5,0,0),"Rim")
	var rotor = Node3D.new()
	rotor.name = "Rotor"
	mount.add_child(rotor)
	for k in range(6):
		var a = TAU*float(k)/6.0
		_prop_part(rotor,"cube","trim",Vector3(cos(a)*diameter*.25,sin(a)*diameter*.25,.10),
			Vector3(diameter*.44,diameter*.105,.16),Vector3(0,0,a+.27),"Blade%d"%k)
	_prop_part(rotor,"cylinder","oxide",Vector3(0,0,.21),Vector3(diameter*.24,.37,diameter*.24),Vector3(PI*.5,0,0),"MotorHub")
	_rotating_fixtures.append({"node":rotor,"speed":speed})

func _city_service_cart(pos: Vector3, yaw: float) -> void:
	# Abandoned compact maintenance tug (not a drivable vehicle). Distinct
	# industrial form, fully colliding chassis in the margin of the avenue.
	var basis = Basis.from_euler(Vector3(0,yaw,0))
	var size = Vector3(2.4,1.45,3.8)
	_box(pos+basis*Vector3(0,.72,0),size,"dark",true,Vector3(0,yaw,0))
	_box(pos+basis*Vector3(0,1.0,-.38),Vector3(2.2,1.08,2.8),"oxide",false,Vector3(0,yaw,0))
	_box(pos+basis*Vector3(0,1.71,.58),Vector3(1.95,.42,1.45),"trim",false,Vector3(0,yaw,0))
	_box_collision(pos+basis*Vector3(0,1.68,.58),Vector3(1.95,.60,1.45),Vector3(0,yaw,0))
	for side in [-1,1]:
		for zoff in [-1.25,1.25]:
			var p = pos+basis*Vector3(side*1.17,.55,zoff)
			_record("cylinder","inset",Transform3D(basis*Basis.from_euler(Vector3(0,0,PI*.5))*Basis.from_scale(Vector3(.95,.52,.95)),p))
			_record("cylinder","trim",Transform3D(basis*Basis.from_euler(Vector3(0,0,PI*.5))*Basis.from_scale(Vector3(.48,.62,.48)),p))
		_box(pos+basis*Vector3(side*.69,1.05,1.98),Vector3(.55,.31,.14),"warm",false,Vector3(0,yaw,0))
	_box(pos+basis*Vector3(0,.46,2.03),Vector3(2.2,.35,.25),"burnished",false,Vector3(0,yaw,0))
	_box(pos+basis*Vector3(0,1.6,.99),Vector3(1.66,.46,.10),"windowdark",false,Vector3(0,yaw,0))

func _cover_barrier(pos: Vector3, yaw: float) -> void:
	var b=Basis.from_euler(Vector3(0,yaw,0))
	_box(pos+Vector3(0,.52,0),Vector3(2.7,1.04,.9),"dark",true,Vector3(0,yaw,0))
	_box(pos+Vector3(0,.75,0),Vector3(2.58,.4,.96),"oxide",false,Vector3(0,yaw,0))
	_box(pos+Vector3(0,1.05,0),Vector3(2.5,.16,.81),"trim",false,Vector3(0,yaw,0))
	for j in range(4):
		var p=pos+b*Vector3(-.90+float(j)*.60,.76,.48)
		_box(p,Vector3(.18,.47,.04),"burnished",false,Vector3(0,yaw,.55))

func _maintenance_bundle(pos: Vector3, side: int) -> void:
	# Small service cabinet and coiled conduit. Position behind avenues,
	# not on any target/anchor. Low massing adds readable tactical cover.
	_box(pos+Vector3(0,.62,0),Vector3(1.75,1.24,1.6),"dark",true)
	_box(pos+Vector3(0,.68,.85),Vector3(1.55,.84,.13),"body")
	_box(pos+Vector3(0,.90,.94),Vector3(1.05,.20,.06),"warm")
	_box(pos+Vector3(0,1.22,0),Vector3(1.65,.16,1.5),"trim")
	_include("thin_ring",pos+Vector3(float(side)*1.23,.40,0),Vector3(1.82,1.82,1.82),"oxide",Vector3(PI*.5,0,PI*.5))
	_box_collision(pos+Vector3(float(side)*1.23,.5,0),Vector3(.47,1.0,1.75))


## Pack repeated non-interactive roof plates per parent/material. This reduces
## dozens of overhead mesh submissions to roughly three material batches per
## roof and shutter while leaving each shutter free to move independently.
func _pack_canopy() -> void:
	var canopy: Node3D = _generated.get_node_or_null("OverheadHull")
	if canopy == null:
		return
	var parents: Array[Node3D] = [canopy]
	parents.append_array(_roof_shutters)
	for parent in parents:
		var groups: Dictionary = {}
		for child in parent.get_children():
			if child is MeshInstance3D:
				var id = child.material_override.get_instance_id()
				if not groups.has(id):
					groups[id] = []
				groups[id].append(child)
		var j = 0
		for id in groups:
			var parts: Array = groups[id]
			var material: Material = parts[0].material_override
			var merged = MeshInstance3D.new()
			merged.name = "PackedHullMaterial_%d" % j
			merged.mesh = _join_mesh_parts(parts,false)
			merged.material_override = material
			merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for part in parts:
				parent.remove_child(part)
				part.queue_free()
			parent.add_child(merged)
			j += 1

## Each cache now has two colored mesh draws instead of 13 small parts.
## Already packed meshes share immutable geometry across all eight caches,
## yet each collision root and its two visuals are destroyed independently.
## Tall story-support components stay named and individually separate.
func _pack_cache_visuals(body: StaticBody3D) -> void:
	var opaque: Array = []
	var marks: Array = []
	for child in body.get_children():
		if child is MeshInstance3D:
			var m = child.material_override as StandardMaterial3D
			if m.emission_enabled:
				marks.append(child)
			else:
				opaque.append(child)
	if _cache_meshes.is_empty():
		_cache_meshes.append(_join_mesh_parts(opaque,true))
		_cache_meshes.append(_join_mesh_parts(marks,true))
	for part in opaque+marks:
		body.remove_child(part)
		part.queue_free()
	var shell = MeshInstance3D.new()
	shell.name = "PackedCacheCasing"
	shell.mesh = _cache_meshes[0]
	shell.material_override = _cache_body_material
	body.add_child(shell)
	var glyphs = MeshInstance3D.new()
	glyphs.name = "PackedCacheMarkings"
	glyphs.mesh = _cache_meshes[1]
	glyphs.material_override = _cache_mark_material
	body.add_child(glyphs)

func _join_mesh_parts(parts: Array, vertex_tint: bool) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for node: MeshInstance3D in parts:
		var xf: Transform3D = node.transform
		var normal_xf: Basis = xf.basis.inverse().transposed()
		var material = node.material_override as StandardMaterial3D
		for surface in range(node.mesh.get_surface_count()):
			var arrays: Array = node.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals = arrays[Mesh.ARRAY_NORMAL]
			var uv = arrays[Mesh.ARRAY_TEX_UV]
			var indices = arrays[Mesh.ARRAY_INDEX]
			var count: int = points.size() if indices==null or indices.size()==0 else indices.size()
			for j in range(count):
				var k: int = j if indices==null or indices.size()==0 else indices[j]
				if normals!=null and normals.size()==points.size():
					st.set_normal((normal_xf*normals[k]).normalized())
				if uv!=null and uv.size()==points.size():
					st.set_uv(uv[k])
				if vertex_tint:
					st.set_color(material.albedo_color)
				st.add_vertex(xf*points[k])
	st.index()
	return st.commit()
