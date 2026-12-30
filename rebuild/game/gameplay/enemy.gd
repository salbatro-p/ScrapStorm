## ScrapStorm: the Locks. Finite-state enemy simulation, authored attack tells,
## capsule/world physics and cover checks. Attack geometry is locked at windup.
## API is stable for the orchestrator; helper methods remain private.
extends CharacterBody3D
class_name ScrapEnemy

signal defeated(enemy: Node3D, scrap: int)
signal cinder_void_resolution(enemy:Node3D,kind:String)
signal footfall(family:String,variant:int,at:Vector3,occluded:bool)
signal attack_warning_started(style:String,at:Vector3,source_id:int)
signal attack_warning_ended(source_id:int)

const Catalog = preload("res://gameplay/enemy_catalog.gd")
const RenderBudget = preload("res://gameplay/render_budget.gd")
const ENVIRONMENT := 1
const PLAYER_LAYER := 2
const ENEMY_LAYER := 4
const GRAVITY := 21.0
# All actors share immutable tell geometry; alpha/tone remain per-instance.
static var _shared_ring_mesh: TorusMesh
static var _shared_guide_mesh: CylinderMesh
static var _shared_signal_mesh: SphereMesh
static var _shared_cone_mesh: ArrayMesh
static var _shared_sweep_cone_mesh: ArrayMesh
static var _shared_lane_mesh: ArrayMesh
static var _shared_piston_lane_mesh: ArrayMesh

enum State { SPAWNING, SEEK, WINDUP, ACTIVE, RECOVER, STAGGER, PHASE_SHIFT, DEAD }

var kind: String = "patrol"
var display_name: String = "Surveyor · 08"
var max_health: float = 30.0
var health: float = 30.0
var state: State = State.SPAWNING
var phase: int = 1
var attack_style: String = ""
var is_boss: bool = false
## True while a visible defensive mechanism is active, false in vulnerable windows.
var guarded: bool = false
var echo_exposed_left:float=0.0
var _echo_mark:MeshInstance3D
## Stable machine key for localized HUD: memory_barrier, frontal_bulwark,
## counter_warning, counter_guard, exposed (or empty for non-defenders).
var guard_status: String = ""
## Exact integrity loss from the most recent accepted hit (after guard scaling).
var last_damage_applied: float = 0.0
var visual_source: String = ""
var player: Node3D
var difficulty: float = 1.0
## Chronometer changes this actor's local simulation rate, never Engine.time_scale.
var slow_remaining: float = 0.0
var slow_factor: float = 1.0

var _profile: Dictionary = {}
var _attack: Dictionary = {}
var _initialized: bool = false
var _remaining: float = 0.0
var _cooldown: float = 0.0
var _attack_number: int = 0
var _attack_direction: Vector3 = Vector3.FORWARD
var _locked_target: Vector3 = Vector3.ZERO
var _attack_origin: Vector3 = Vector3.ZERO
var _hit_committed: bool = false
var _elapsed: float = 0.0
var _orbit_sign: float = 1.0
var decision_seed:int=0
var _obstacle_clock: float = 0.0
var _visibility_clock: float = 0.0
var _cached_visibility: bool = true
var _steer_bias: Vector3 = Vector3.ZERO
# Normal-fighter perception and intent are independent of the attack state.
# A sector spawn announces the initial disturbance once; ongoing pursuit
# must be supported by a sight/motion stimulus or finite last-known memory.
var tactical_intent: String = "watch"
var perception_source: String = "none"
var remembered_target := Vector3.ZERO
var memory_remaining := 0.0
var perception_samples := 0
var _initial_disturbance := true
var _home := Vector3.ZERO
var _patrol_index := 0
var _patrol_wait := 0.8
var _patrol_blocked := 0.0
var _post_attack_left := 0.0
var _last_attack_hit := false
var _tactical_goal := Vector3.ZERO
var _perceived_visible := false
var _patrol_safe := true

var _orison_stall:=0.0
var _orison_recovery_left:=0.0
var _orison_recovery_dir:=Vector3.ZERO
var orison_recoveries:=0
# Occluded corner recovery is deliberately bounded and event-driven. Probe the
# real swept capsule only after measured standstill, not on every enemy tick.
const CORNER_STEP:=1.45
const CORNER_LIMIT:=56
const CORNER_FRAME_EXPANSIONS:=2
static var _corner_budget_frame:=-1
static var _corner_budget_left:=0
const CORNER_DIRS=[Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(-1,-1),Vector2i(1,-1)]
var _corner_anchor:=Vector3.ZERO
var _corner_watch:=0.0
var _corner_retry:=0.0
var _corner_origin:=Vector3.ZERO
var _corner_target:=Vector3.ZERO
var _corner_open:Array[Vector2i]=[]
var _corner_parent:Dictionary={}
var _corner_cost:Dictionary={}
var _corner_closed:Dictionary={}
var _corner_path:Array[Vector3]=[]
var _corner_progress:=0.0
var _corner_last_distance:=INF
var corner_searches:=0
var corner_sweeps:=0

var _knockback: Vector3 = Vector3.ZERO
var _death_signaled: bool = false
var _animation: AnimationPlayer
var _clip_cache: Dictionary = {}
var _animation_clip: StringName
var _animation_rate: float = 1.0
var _animation_locked: bool = false
var _loc_motion:=Vector3.ZERO
var _loc_idle_time:=0.0
var _loc_walking:=false
var _loc_contact_run:=false
var _enemy_step_travel:=0.0
var _enemy_step_phase:=-1.0
var _enemy_step_cooldown:=0.0
var _enemy_step_count:=0
# Authored planted stroke speeds, derived from each role's own rigid leg cycle.
const CONTACT_GAIT_SPEED={"erased":1.652173913,"rust":1.5,"captain":1.719298246,"silence":1.254237288,"zero":1.959183673}
var _model: Node3D
var _asset_instance: Node3D
var _detail_pack: PackedScene
var _distance_pack: PackedScene
var lod_level: int = 0
var lod_switches: int = 0
var _lod_clock: float = 0.0
var _collider: CollisionShape3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _guide: MeshInstance3D
var _guide_mat: StandardMaterial3D
var _sweep_core:MeshInstance3D
var _sweep_core_mat:StandardMaterial3D
var _generic_warning_active:=false
var _sweep_voice:AudioStreamPlayer3D
var _sweep_voice_rate:=1.0
const PALIMPSEST_WARN_AUDIO="res://assets/audio/palimpsest_warn.wav"
const PALIMPSEST_SWEEP_AUDIO="res://assets/audio/palimpsest_sweep.wav"
const TIDE_CHARGE_AUDIO="res://assets/audio/tide_charge.wav"
const TIDE_SWEEP_AUDIO="res://assets/audio/tide_sweep.wav"
const MERIDIAN_WARNING_AUDIO="res://assets/audio/meridian_warning.wav"
const MERIDIAN_RING_AUDIO="res://assets/audio/meridian_ringwave.wav"
const GYRE_WARNING_AUDIO="res://assets/audio/gyre_warning.wav"
const GYRE_PISTON_AUDIO="res://assets/audio/gyre_piston.wav"
var _sweep_prev_angle:=0.0
var _sweep_sign:=1.0
const SWEEP_HALF:=0.9272952180016122
const RING_SEGMENTS:=48
const RING_START:=.65
var _ringwave:MeshInstance3D
var _ringwave_mesh:ImmediateMesh
var _ringwave_mat:StandardMaterial3D
var _ringwave_occlusion:=PackedFloat32Array()
var _ringwave_radius:=0.0
var _ringwave_player_distance:=0.0
var prism_exposed:=false
var inertia_exposed:=false
var palimpsest_exposed:=false
var orison_exposed:=false
const ORISON_WARN_AUDIO="res://assets/audio/orison_warn.wav"
const ORISON_RING_AUDIO="res://assets/audio/orison_wave.wav"
var _palimpsest_lateral_bias:=0.0
var _palimpsest_pattern_time:=0.0
var _cone: MeshInstance3D
var _lane: MeshInstance3D
var _area_mat: StandardMaterial3D
var _impact: MeshInstance3D
var _impact_mat: StandardMaterial3D
var _impact_time: float = 0.0
var _impact_center: Vector3
var _impact_radius: float = 1.0
var _light: MeshInstance3D
var _light_mat: StandardMaterial3D
var _hurt: MeshInstance3D
var _hurt_mat: StandardMaterial3D
var _hurt_time: float = 0.0
var _chrono: MeshInstance3D
var _chrono_mat: StandardMaterial3D
var _guard_shell: Node3D
var _guard_fill: StandardMaterial3D
var _guard_bands: StandardMaterial3D
var _guard_flash_time: float = 0.0
var _guard_tone: Color = Color("#82dfff")
var _parry_remaining: float = 0.0
var _parry_pending: bool = false
var _parry_delay: float = 0.0
var _parry_rearm_clock: float = 0.0
var _repeat_window: float = 0.0
var _repeat_count: int = 0
var _last_repeat_direction := Vector3.ZERO
var _visual_base_height: float = 0.0
var _mobile_budget := false
# Only ordinary actors in the optical-blackout chapter reduce idle self glow.
# The attack tells, hurt markers, sound and combat state stay untouched.
var deep_dark_idle:=false
var _dark_emit_cache:Dictionary={}


# FNV-1a over content-derived identifiers, not runtime Object IDs. This
# preserves staggered sensor schedules even if art resources are added/removed.
static func stable_spawn_seed(actor_kind:String,at:Vector3,spawn_key:int=-1)->int:
	var text:="%s|%d|%d|%d|%d"%[actor_kind,roundi(at.x*100.),roundi(at.y*100.),roundi(at.z*100.),spawn_key]
	var result:int=2166136261
	for c in text.to_utf8_buffer():result=((result^int(c))*16777619)&0xffffffff
	return result&0x7fffffff

func configure(actor_kind: String, target_player: Node3D, level: float = 1.0, spawn_key:int=-1) -> void:
	kind = actor_kind if Catalog.valid_kind(actor_kind) else "patrol"
	decision_seed=stable_spawn_seed(kind,position,spawn_key)
	player = target_player
	difficulty = clampf(level if is_finite(level) else 1.0, 0.6, 1.8)
	_profile = Catalog.get_profile(kind)
	display_name = String(_profile["name"])
	is_boss = bool(_profile["boss"])
	max_health = float(_profile["health"]) * lerpf(1.0, difficulty, 0.75)
	health = max_health
	phase = 1
	_death_signaled = false
	if is_inside_tree() and is_node_ready():
		_setup()

func _ready() -> void:
	if _profile.is_empty():
		decision_seed=stable_spawn_seed(kind,position)
		_profile = Catalog.get_profile(kind)
		if not is_instance_valid(player):
			# Allows the scene to be added first, then configure() called.
			set_physics_process(false)
			return
	_setup()

func _setup() -> void:
	if not is_in_group("enemy"):
		add_to_group("enemy")
	collision_layer = ENEMY_LAYER
	collision_mask = ENVIRONMENT | PLAYER_LAYER | ENEMY_LAYER
	# The wide Gyrekeeper capsule exhibited a one-frame 0.175m downward
	# snap at a pillar corner using 0.35m; constrain this actor only.
	floor_snap_length = 0.12 if kind=="gyrekeeper" else 0.35
	floor_max_angle = deg_to_rad(50)
	max_slides = 4
	safe_margin = 0.025
	# Clamped models make spawn order independent. Important for hot testing and save reload.
	if _initialized:
		_end_generic_warning()
		for old: Node in [_model, _collider, _ring, _guide, _cone, _lane, _impact, _light, _hurt, _chrono, _guard_shell, _echo_mark, _sweep_core, _sweep_voice, _ringwave]:
			if is_instance_valid(old):
				remove_child(old)
				old.queue_free()
	_initialized = true
	_animation = null
	_asset_instance = null
	_detail_pack = null
	_distance_pack = null
	lod_level = 0
	lod_switches = 0
	_lod_clock = float(decision_seed%7)*0.045
	_clip_cache.clear()
	_animation_clip = &""
	_animation_rate = 1.0
	_animation_locked = false
	_loc_motion=Vector3.ZERO;_loc_idle_time=0.0;_loc_walking=false;_loc_contact_run=false
	_enemy_step_travel=0.0;_enemy_step_phase=-1.0;_enemy_step_cooldown=0.0;_enemy_step_count=0
	slow_remaining = 0.0
	slow_factor = 1.0
	velocity = Vector3.ZERO
	_knockback = Vector3.ZERO
	_attack_number = 0
	_obstacle_clock = 0.0
	_visibility_clock = 0.0
	_cached_visibility = true
	_steer_bias = Vector3.ZERO
	tactical_intent="watch";perception_source="none";remembered_target=global_position;memory_remaining=0.0
	perception_samples=0;_initial_disturbance=true;_home=global_position;_patrol_index=decision_seed%4
	_patrol_wait=0.8;_patrol_blocked=0.0;_post_attack_left=0.0;_last_attack_hit=false;_tactical_goal=global_position;_perceived_visible=false;_patrol_safe=true
	_reset_orison_recovery();orison_recoveries=0
	_clear_corner();corner_searches=0;corner_sweeps=0
	_attack.clear()
	attack_style = ""
	_impact_time = 0.0
	_hurt_time = 0.0
	_guard_shell = null
	_echo_mark=null
	_sweep_core=null
	_sweep_voice=null
	_ringwave=null;_ringwave_mesh=null;_ringwave_occlusion.clear();_ringwave_radius=0;prism_exposed=false;inertia_exposed=false
	echo_exposed_left=0.0
	_guard_flash_time = 0.0
	_parry_remaining = 0.0
	_parry_pending = false
	_parry_delay = 0.0
	_parry_rearm_clock = 0.0
	_repeat_window = 0.0
	_repeat_count = 0
	_last_repeat_direction = Vector3.ZERO
	guarded = false
	guard_status = ""
	last_damage_applied = 0.0
	_release_attack_slot()
	_hit_committed = false
	_orbit_sign = -1.0 if decision_seed % 2 == 0 else 1.0
	_collider = CollisionShape3D.new()
	_collider.name = "WorldCapsule"
	var capsule := CapsuleShape3D.new()
	capsule.radius = float(_profile["radius"])
	capsule.height = maxf(float(_profile["height"]), capsule.radius * 2.0 + 0.01)
	_collider.shape = capsule
	_collider.position.y = capsule.height * 0.5
	add_child(_collider)
	_make_visual()
	_make_telegraphs()
	_make_guard()
	_elapsed = 0.0
	_remaining = 1.10 if is_boss else 1.0
	_cooldown = 0.45 + float(decision_seed % 4) * 0.14
	state = State.SPAWNING
	_update_guard(0.0)
	_play_animation("Idle")
	set_physics_process(true)

func _distance_threshold(profile:String)->float:
	var d:=12.0 if profile=="performance" else (29.0 if profile=="quality" else 22.0)
	return d+8.0 if is_boss else d

func _make_visual() -> void:
	visual_source=""
	_model=Node3D.new();_model.name="ActorVisual";add_child(_model)
	var preset:=str(player.get_meta("graphics_preset","balanced")) if is_instance_valid(player) else "balanced"
	_mobile_budget=preset=="performance"
	var lod_path:="res://assets/characters/lod1/%s.glb"%kind
	if ResourceLoader.exists(lod_path,"PackedScene"):_distance_pack=ResourceLoader.load(lod_path,"PackedScene") as PackedScene
	var distance:=global_position.distance_to(player.global_position) if is_instance_valid(player) else 0.0
	var use_far:=_distance_pack!=null and _mobile_budget and distance>_distance_threshold(preset)
	var scene_path:=lod_path if use_far else RenderBudget.actor_path(kind,_mobile_budget)
	var pack:=_distance_pack if use_far else (load(scene_path) as PackedScene if ResourceLoader.exists(scene_path,"PackedScene") else null)
	if pack:
		var instance:=pack.instantiate()
		if instance is Node3D:
			_model.add_child(instance);_asset_instance=instance;_animation=_search_animation(instance)
			visual_source=scene_path;lod_level=1 if use_far else 0
			if not use_far:RenderBudget.mark_actor(instance,kind,scene_path)
		else:instance.free()
	if visual_source.is_empty():
		_visual_base_height=0.0;_make_fallback();visual_source="fallback"
	_visual_base_height=_model.position.y
	set_render_budget(_mobile_budget)

func set_render_budget(low:bool)->void:
	_mobile_budget=low
	if is_instance_valid(_asset_instance) and lod_level==0:
		if RenderBudget.set_actor_profile(_asset_instance,low):
			visual_source=str(_asset_instance.get_meta("actor_mesh_profile",visual_source))
			_apply_dark_idle_materials()
			return
	if is_instance_valid(_model):RenderBudget.apply_actor(_model,low)
	_apply_dark_idle_materials()

func _apply_dark_idle_materials()->void:
	if not deep_dark_idle or is_boss or not is_instance_valid(_model):return
	var live_sources:Dictionary={}
	for item:MeshInstance3D in _model.find_children("*","MeshInstance3D",true,false):
		if item.mesh==null:continue
		for surface in item.mesh.get_surface_count():
			var active:=item.get_active_material(surface) as BaseMaterial3D
			if active==null or not active.emission_enabled:continue
			var id:=active.get_instance_id()
			live_sources[id]=true
			var dark:BaseMaterial3D=_dark_emit_cache.get(id)
			if dark==null:
				dark=active.duplicate() as BaseMaterial3D
				dark.emission_energy_multiplier=minf(active.emission_energy_multiplier*.10,.12)
				_dark_emit_cache[id]=dark
			item.set_surface_override_material(surface,dark)
	for id in _dark_emit_cache.keys():
		if not live_sources.has(id):_dark_emit_cache.erase(id)

func _update_lod(distance:float,delta:float)->void:
	if _distance_pack==null or not is_instance_valid(_asset_instance) or state==State.DEAD:return
	_lod_clock-=delta
	if _lod_clock>0.0:return
	_lod_clock=0.34
	var preset:=str(player.get_meta("graphics_preset","balanced"))
	var far_threshold:=_distance_threshold(preset)
	var next:=lod_level
	if lod_level==0 and distance>far_threshold:next=1
	elif lod_level==1 and distance<far_threshold-4.0:next=0
	if next==lod_level:return
	# Preserve animation phase, custom torso offsets, collision and AI state.
	# Swapping the child only never moves the actor or modifies its capsule.
	var path:=("res://assets/characters/lod1/%s.glb"%kind) if next==1 else RenderBudget.actor_path(kind,_mobile_budget)
	var pack:=_distance_pack if next==1 else (load(path) as PackedScene)
	if pack==null:return
	var instance:=pack.instantiate()
	if not instance is Node3D:instance.free();return
	if next==0:RenderBudget.mark_actor(instance,kind,path)
	var next_animation:=_search_animation(instance)
	if next_animation==null:instance.free();return
	var clip:=_animation_clip
	var normalized:=0.0
	var old_active:=true
	if is_instance_valid(_animation):
		old_active=_animation.active
		if _animation.current_animation_length>0.0:normalized=clampf(_animation.current_animation_position/_animation.current_animation_length,0.0,1.0)
		if not _animation.current_animation.is_empty():clip=StringName(_animation.current_animation)
		if not clip.is_empty() and not next_animation.has_animation(clip):instance.free();return
	var old:=_asset_instance
	_model.remove_child(old);old.queue_free()
	_model.add_child(instance);_asset_instance=instance;_animation=next_animation
	RenderBudget.apply_actor(instance,_mobile_budget)
	_dark_emit_cache.clear();_apply_dark_idle_materials()
	_clip_cache.clear()
	if not clip.is_empty():
		var animation_data:=_animation.get_animation(clip)
		if animation_data and (str(clip).to_lower().ends_with("idle") or str(clip).to_lower().ends_with("walk") or str(clip).to_lower().ends_with("striderun")):animation_data.loop_mode=Animation.LOOP_LINEAR
		_animation.play(clip,0.0,1.0)
		_animation.seek(normalized*_animation.current_animation_length,true)
		_animation_clip=clip
	_animation.speed_scale=0.0 if _animation_locked else _animation_rate*slow_factor
	_animation.active=old_active
	lod_level=next;lod_switches+=1
	visual_source=path

func _make_fallback() -> void:
	var h := float(_profile["height"])
	var r := float(_profile["radius"])
	var tone: Color = _profile["tone"]
	var armor := _material(tone.darkened(0.48), false)
	var metal := _material(tone, false)
	var core := _material(tone.lightened(0.6), true)
	# Different test silhouettes preserve visible actors while authored models are imported.
	if kind == "patrol":
		_piece(SphereMesh.new(), Vector3(0, h*0.63, 0), Vector3(r*1.8, h*0.53, r*1.4), armor)
		_piece(BoxMesh.new(), Vector3(0,h*0.65,-r*0.76), Vector3(r*1.45, h*0.15, 0.08), core)
		for side: float in [-1.0, 1.0]:
			_piece(BoxMesh.new(), Vector3(side*r*0.94,h*0.62,0), Vector3(r*0.5,h*0.24,r*1.75), metal)
	elif kind == "beast":
		_piece(BoxMesh.new(), Vector3(0,h*0.73,0),Vector3(r*1.2,h*0.46,r*2.55), armor)
		_piece(SphereMesh.new(),Vector3(0,h*0.66,-r*1.36),Vector3(r,h*0.45,r*1.2),metal)
		_piece(BoxMesh.new(),Vector3(0,h*0.68,-r*1.9),Vector3(r*0.74,h*0.14,0.08),core)
		for side: float in [-1.0,1.0]:
			for back: float in [-1.0,1.0]:
				_piece(BoxMesh.new(),Vector3(side*r*0.62,h*0.26,back*r*0.7),Vector3(r*0.35,h*0.52,r*0.42),metal)
	else:
		_piece(BoxMesh.new(),Vector3(0,h*0.62,0),Vector3(r*1.36,h*0.33,r*0.83),armor)
		_piece(SphereMesh.new(),Vector3(0,h*0.87,0),Vector3(r*1.05,h*0.18,r*0.88),metal)
		_piece(BoxMesh.new(),Vector3(0,h*0.86,-r*0.43),Vector3(r*0.72,h*0.045,0.04),core)
		_piece(SphereMesh.new(),Vector3(0,h*0.67,-r*0.43),Vector3(r*0.76,h*0.12,0.15),core)
		for side: float in [-1.0,1.0]:
			_piece(BoxMesh.new(),Vector3(side*r*0.93,h*0.62,0),Vector3(r*0.44,h*0.32,r*0.53),metal)
			_piece(BoxMesh.new(),Vector3(side*r*0.45,h*0.22,0),Vector3(r*0.42,h*0.44,r*0.63),armor)

func _piece(mesh: PrimitiveMesh, at: Vector3, size: Vector3, material: Material) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.scale = size
	piece.position = at
	_model.add_child(piece)

func _material(tone: Color, luminous: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tone
	if luminous:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = Color(tone.r,tone.g,tone.b,1)
		m.emission_energy_multiplier = 1.35
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		m.metallic = 0.42
		m.roughness = 0.58
	return m

func _search_animation(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found := _search_animation(child)
		if found != null:
			return found
	return null

func _find_clip(wanted: String) -> StringName:
	if not is_instance_valid(_animation):
		return &""
	var goal := wanted.to_lower()
	if _clip_cache.has(goal):
		return StringName(_clip_cache[goal])
	for clip: StringName in _animation.get_animation_list():
		var key := String(clip).to_lower()
		if key == goal or key.ends_with("/" + goal) or key.ends_with("|" + goal):
			_clip_cache[goal] = clip
			return clip
	for clip: StringName in _animation.get_animation_list():
		if String(clip).to_lower().contains(goal):
			_clip_cache[goal] = clip
			return clip
	_clip_cache[goal] = &""
	return &""

func _play_animation(wanted: String, speed: float = 1.0) -> bool:
	var found := _find_clip(wanted)
	if found == &"":
		return false
	var goal := wanted.to_lower()
	if _animation_clip != found or _animation_locked:
		var data := _animation.get_animation(found)
		if data != null:
			data.loop_mode = Animation.LOOP_LINEAR if goal in ["idle","walk","striderun"] else Animation.LOOP_NONE
		_animation.play(found,0.12,1.0)
		_animation_clip = found
	_animation_locked = false
	_animation_rate = speed
	_animation.speed_scale = _animation_rate * slow_factor
	return true

func _set_attack_pose(progress: float) -> void:
	var found := _find_clip("Attack")
	if found == &"":
		return
	var data := _animation.get_animation(found)
	if _animation_clip != found or not _animation_locked:
		data.loop_mode = Animation.LOOP_NONE
		_animation.play(found,0.0,1.0)
		_animation_clip = found
	_animation_locked = true
	_animation.speed_scale = 0.0
	# Character artists authored strike apex at the 0.5 phase. Drive that pose
	# from the actual combat state, not independent clip playback. Slow-time
	# naturally stretches the pose because state timers are local clocks.
	_animation.seek(clampf(progress,0.0,1.0)*data.length,true)

func _sync_attack_pose() -> void:
	if state == State.WINDUP:
		var duration := maxf(0.01,float(_attack["windup"])*(0.96 if phase == 3 else 1.0))
		_set_attack_pose(0.5*(1.0-_remaining/duration))
	elif state == State.ACTIVE:
		var duration := float(_attack.get("active",0.14)) if attack_style in ["charge","sweep","ringwave"] else 0.14
		var final_pose := 0.82 if attack_style in ["charge","sweep","ringwave"] else 0.62
		_set_attack_pose(lerpf(0.5,final_pose,1.0-clampf(_remaining/duration,0.0,1.0)))
	elif state == State.RECOVER:
		var duration := maxf(0.01,float(_attack.get("recover",0.8)))
		var first_pose := 0.82 if attack_style in ["charge","sweep","ringwave"] else 0.62
		_set_attack_pose(lerpf(first_pose,1.0,1.0-clampf(_remaining/duration,0.0,1.0)))

func _make_telegraphs() -> void:
	var tone: Color = _profile["telegraph"]
	if not is_instance_valid(_shared_ring_mesh):
		_shared_ring_mesh = TorusMesh.new()
		_shared_ring_mesh.inner_radius = 0.88
		_shared_ring_mesh.outer_radius = 1.0
		_shared_ring_mesh.rings = 24
		_shared_ring_mesh.ring_segments = 8
	if not is_instance_valid(_shared_guide_mesh):
		_shared_guide_mesh = CylinderMesh.new()
		_shared_guide_mesh.top_radius = 0.034
		_shared_guide_mesh.bottom_radius = 0.034
		_shared_guide_mesh.height = 1.0
		_shared_guide_mesh.radial_segments = 6
	_ring_mat = _material(tone, true)
	_ring_mat.albedo_color.a = 0.8
	_ring = _make_marker("IncomingArea",_shared_ring_mesh,_ring_mat)
	_guide_mat = _material(tone, true)
	_guide_mat.albedo_color.a = 0.82
	_guide = _make_marker("AttackDirection",_shared_guide_mesh,_guide_mat)
	_area_mat = _material(tone,true)
	_area_mat.vertex_color_use_as_albedo = true
	_area_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Border and light interior share one authored geometry/vertex-alpha surface.
	_cone = null
	_lane = null
	for attack: Dictionary in _profile["attacks"]:
		if attack["style"] in ["melee","sweep"] and not is_instance_valid(_cone):
			if kind in ["tidewarden","palimpsest"]:
				if not is_instance_valid(_shared_sweep_cone_mesh):
					_shared_sweep_cone_mesh = _sweep_cone_mesh()
				_cone = _make_marker("IncomingCone",_shared_sweep_cone_mesh,_area_mat)
			else:
				if not is_instance_valid(_shared_cone_mesh):
					_shared_cone_mesh = _cone_mesh()
				_cone = _make_marker("IncomingCone",_shared_cone_mesh,_area_mat)
		if attack["style"] in ["charge","piston"]:
			if not is_instance_valid(_shared_lane_mesh):
				_shared_lane_mesh = _lane_mesh(false)
			if attack["style"]=="piston" and not is_instance_valid(_shared_piston_lane_mesh):
				_shared_piston_lane_mesh = _lane_mesh(true)
			if not is_instance_valid(_lane):
				_lane = _make_marker("ChargeLane",_shared_lane_mesh,_area_mat)
	if kind in ["tidewarden","palimpsest"]:
		_sweep_core_mat=_material(Color("#e1fff5"),true)
		_sweep_core=_make_marker("TideSweepCore",_shared_guide_mesh,_sweep_core_mat)
	if kind in ["tidewarden","cartographer","gyrekeeper","palimpsest","orisonwarden"]:
		# One cancellable spatial voice follows attack state, not generic effects.
		_sweep_voice=AudioStreamPlayer3D.new()
		_sweep_voice.bus=&"Cues"
		_sweep_voice.name="TideSignatureVoice" if kind=="tidewarden" else ("GyreSignatureVoice" if kind=="gyrekeeper" else "MeridianSignatureVoice")
		_sweep_voice.unit_size=7.0
		_sweep_voice.max_distance=26.0
		_sweep_voice.max_db=-6.0
		_sweep_voice.volume_db=-3.0
		_sweep_voice.position.y=float(_profile["height"])*.63
		add_child(_sweep_voice)
	if kind in ["cartographer","orisonwarden"]:
		_ringwave_mesh=ImmediateMesh.new()
		_ringwave_mat=_material(Color("#ffe0a0") if kind=="orisonwarden" else Color("#e7b7fa"),true)
		_ringwave_mat.albedo_color=Color(1,1,1,.86)
		_ringwave_mat.vertex_color_use_as_albedo=true
		_ringwave_mat.emission_enabled=false
		_ringwave_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		_ringwave=_make_marker("MeridianRingwave",_ringwave_mesh,_ringwave_mat)
	_impact_mat = _material(tone, true)
	_impact_mat.albedo_color.a = 0.85
	_impact = _make_marker("AttackImpact",_shared_ring_mesh,_impact_mat)
	if not is_instance_valid(_shared_signal_mesh):
		_shared_signal_mesh = SphereMesh.new()
		_shared_signal_mesh.radius = 0.12
		_shared_signal_mesh.height = 0.24
		_shared_signal_mesh.radial_segments = 8
		_shared_signal_mesh.rings = 4
	_light_mat = _material(tone, true)
	_light_mat.albedo_color.a = 0.96
	_light = MeshInstance3D.new()
	_light.name = "EnemySignal"
	_light.mesh = _shared_signal_mesh
	_light.material_override = _light_mat
	_light.position.y = float(_profile["height"]) + 0.14
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_light)
	_light.visible = false
	_hurt_mat = _material(Color("#fff1cc"),true)
	_hurt_mat.albedo_color.a = 0.88
	_hurt = _make_marker("DamageFeedback",_shared_ring_mesh,_hurt_mat)
	_chrono_mat = _material(Color("#78d7ff"),true)
	_chrono_mat.albedo_color.a = 0.72
	_chrono = _make_marker("ChronometerField",_shared_ring_mesh,_chrono_mat)

# Ground tell shapes encode the actual test geometry, not a decorative radius.
# These unit meshes are created once on actor setup; state uses only transforms.
func _append_tri(vertices: PackedVector3Array, colors: PackedColorArray, a: Vector3, b: Vector3, c: Vector3, alpha: float) -> void:
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	for i in 3:
		colors.append(Color(1,1,1,alpha))

func _append_quad(vertices: PackedVector3Array, colors: PackedColorArray, a: Vector3,b: Vector3,c: Vector3,d: Vector3,alpha: float) -> void:
	_append_tri(vertices,colors,a,b,c,alpha)
	_append_tri(vertices,colors,a,c,d,alpha)

func _ground_mesh(vertices: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return surface

func _cone_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var half_angle := acos(0.60) # exactly the committed directional hit test
	for i in range(18):
		var a := lerpf(-half_angle,half_angle,float(i)/18.0)
		var b := lerpf(-half_angle,half_angle,float(i+1)/18.0)
		var da := Vector3(sin(a),0,-cos(a))
		var db := Vector3(sin(b),0,-cos(b))
		_append_tri(vertices,colors,Vector3.ZERO,da*0.945,db*0.945,0.13)
		_append_quad(vertices,colors,da*0.945,da,db,db*0.945,0.96)
	for edge: float in [-half_angle,half_angle]:
		var end := Vector3(sin(edge),0,-cos(edge))
		var inward := Vector3(sin(edge-signf(edge)*0.045),0,-cos(edge-signf(edge)*0.045))
		_append_tri(vertices,colors,Vector3.ZERO,end,inward,0.96)
	return _ground_mesh(vertices,colors)

# Distinct warning for the sweeping signature: three broken arcs make the
# extent legible from a low first-person camera without another render pass.
func _sweep_cone_mesh() -> ArrayMesh:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	for i in range(24):
		var a:=lerpf(-SWEEP_HALF,SWEEP_HALF,float(i)/24.0)
		var b:=lerpf(-SWEEP_HALF,SWEEP_HALF,float(i+1)/24.0)
		var da:=Vector3(sin(a),0,-cos(a))
		var db:=Vector3(sin(b),0,-cos(b))
		_append_tri(vertices,colors,Vector3.ZERO,da*.96,db*.96,.27)
		_append_quad(vertices,colors,da*.96,da,db,db*.96,.98)
		if i%3!=2:
			for r in [.34,.65]:
				_append_quad(vertices,colors,da*(r-.012),da*r,db*r,db*(r-.012),.82)
	for edge:float in [-SWEEP_HALF,SWEEP_HALF]:
		var end:=Vector3(sin(edge),0,-cos(edge))
		var inner:=Vector3(sin(edge-signf(edge)*.025),0,-cos(edge-signf(edge)*.025))
		_append_tri(vertices,colors,Vector3.ZERO,end,inner,.96)
	return _ground_mesh(vertices,colors)

## A second visual channel distinguishes the moving dash (chevrons) from
## a stationary piston strike (transverse shutter bands). Exact hazard bounds,
## one surface, no overlapping transparent faces or extra render pass.
func _lane_mesh(piston:bool=false) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	# The interior is partitioned into contiguous nonoverlapping strips.
	# Outer boundaries and front cap remain at their original positions.
	var xs:Array=[-.92,0.0,.92] if not piston else [-.92,.92]
	var rows:Array=[0.0,.025,.19,.245,.40,.455,.61,.665,.82,.875,1.0] if not piston else [0.0,.025,.15,.215,.32,.385,.49,.555,.66,.725,.83,.895,1.0]
	for i in rows.size()-1:
		var near:float=rows[i]
		var far:float=rows[i+1]
		var opacity:float=.78 if i==0 else (.13 if i%2==1 else (.72 if not piston else .66))
		for j in xs.size()-1:
			var a:float=xs[j]
			var b:float=xs[j+1]
			var na:=_lane_row_z(near,a,piston)
			var nb:=_lane_row_z(near,b,piston)
			var fa:=_lane_row_z(far,a,piston)
			var fb:=_lane_row_z(far,b,piston)
			_append_quad(vertices,colors,Vector3(a,0,na),Vector3(b,0,nb),Vector3(b,0,fb),Vector3(a,0,fa),opacity)
	for edge: float in [-1.0,1.0]:
		var inner := edge*0.92
		_append_quad(vertices,colors,Vector3(edge,0,0),Vector3(inner,0,0),Vector3(inner,0,-1),Vector3(edge,0,-1),0.96)
	return _ground_mesh(vertices,colors)

func _lane_row_z(depth:float,x:float,piston:bool)->float:
	if piston or depth<=.025 or depth>=1.0:return -depth
	# Tips point forward (negative Z); rows remain monotonic.
	return -depth+.105*absf(x)/.92

func _make_guard() -> void:
	if kind not in ["silence","rust","zero","witness","cartographer","gyrekeeper","palimpsest","orisonwarden"]:
		return
	_guard_shell = Node3D.new()
	_guard_shell.name = "ListenerWard" if kind=="orisonwarden" else "TemplateWard" if kind=="palimpsest" else "MemoryBarrier" if kind=="silence" else ("FrontalBulwark" if kind=="rust" else ("MeridianWard" if kind=="cartographer" else ("InertiaWard" if kind=="gyrekeeper" else "CounterGuard")))
	add_child(_guard_shell)
	var radius := float(_profile["radius"])
	var height := float(_profile["height"])
	_guard_tone = Color("#66e5db") if kind=="orisonwarden" else Color("#82dfff") if kind == "silence" else (Color("#ffbc73") if kind in ["rust","gyrekeeper"] else (Color("#a2ebda") if kind=="palimpsest" else Color("#d5b4ff")))
	_guard_fill = _material(_guard_tone,true)
	_guard_fill.albedo_color = Color(_guard_tone.r,_guard_tone.g,_guard_tone.b,0.09)
	_guard_fill.emission_energy_multiplier = 0.15
	_guard_fill.cull_mode = BaseMaterial3D.CULL_BACK
	_guard_bands = _material(_guard_tone,true)
	_guard_bands.albedo_color = Color(_guard_tone.r,_guard_tone.g,_guard_tone.b,0.70)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.947
	hoop.outer_radius = 1.0
	hoop.rings = 24 if kind in ["silence","witness"] else (3 if kind=="cartographer" else (4 if kind=="gyrekeeper" else 6))
	hoop.ring_segments = 8
	if kind in ["silence","witness"]:
		# Soft cyan bubble plus three readable outline bands: the only omnidirectional barrier.
		var shell := MeshInstance3D.new()
		var dome := SphereMesh.new()
		dome.radius = 1.0
		dome.height = 2.0
		dome.radial_segments = 24
		dome.rings = 12
		shell.mesh = dome
		shell.scale = Vector3(radius*1.65,height*0.54,radius*1.65)
		shell.position.y = height*0.53
		shell.material_override = _guard_fill
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_guard_shell.add_child(shell)
		for level: float in [0.30,0.78]:
			_guard_band(hoop,Vector3(0,height*level,0),Vector3(radius*1.49,0.24,radius*1.49),Vector3.ZERO)
		_guard_band(hoop,Vector3(0,height*0.53,0),Vector3(radius*1.65,0.17,height*0.54),Vector3(PI*0.5,0,0))
	elif kind=="cartographer":
		# Three open triangular rulings, not the Witness's opaque bubble.
		# Disappearance is linked only to the real optical ward circuit.
		for angle in [0.0,TAU/3.0,TAU*2.0/3.0]:
			_guard_band(hoop,Vector3(0,height*.54,0),Vector3(radius*1.28,.16,height*.45),Vector3(PI*.5,angle,0))
	elif kind=="gyrekeeper":
		# Three angular bands read as a locked industrial actuator, not a
		# spherical shield or the Cartographer's optical triangles.
		for level in [.28,.53,.78]:
			_guard_band(hoop,Vector3(0,height*level,0),Vector3(radius*1.40,.24,radius*1.40),Vector3(0,PI*.25,0))
	elif kind=="orisonwarden":
		# Intersecting aperture rims identify a paired listening ward.
		for angle in [0.0,PI*.5]:
			_guard_band(hoop,Vector3(0,height*.55,0),Vector3(radius*1.45,.18,height*.50),Vector3(PI*.5,angle,0))
		_guard_band(hoop,Vector3(0,height*.27,0),Vector3(radius*1.40,.17,radius*1.40),Vector3.ZERO)
	elif kind=="palimpsest":
		# Offset indexing rails distinguish the template ward from prior bosses.
		for level in [.27,.58,.80]:
			_guard_band(hoop,Vector3(0,height*level,0),Vector3(radius*1.37,.20,radius*1.25),Vector3(.18,PI*.25,0))
	elif kind=="rust":
		# The planar copper hex is visibly frontal; no deceptive full-body shield.
		var shield := MeshInstance3D.new()
		var plate := CylinderMesh.new()
		plate.radial_segments = 6
		plate.top_radius = 1.0
		plate.bottom_radius = 1.0
		plate.height = 0.045
		shield.mesh = plate
		shield.material_override = _guard_fill
		shield.position = Vector3(0,height*0.57,-radius*1.14)
		shield.rotation.x = PI*0.5
		shield.scale = Vector3(radius*1.26,1.0,height*0.41)
		shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_guard_shell.add_child(shield)
		_guard_band(hoop,shield.position+Vector3.FORWARD*0.03,Vector3(radius*1.26,0.22,height*0.41),Vector3(PI*0.5,0,0))
	else:
		# Brief defensive parry: crossed lilac braces, unlike Rust's hex or Silence's shell.
		var brace_mesh := BoxMesh.new()
		brace_mesh.size = Vector3(0.075,height*0.43,0.075)
		for angle: float in [-PI*0.23,PI*0.23]:
			var brace := MeshInstance3D.new()
			brace.mesh = brace_mesh
			brace.material_override = _guard_bands
			brace.position = Vector3(0,height*0.62,-radius*1.1)
			brace.rotation.z = angle
			brace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_guard_shell.add_child(brace)

func _guard_band(mesh: TorusMesh, pos: Vector3, size: Vector3, angles: Vector3) -> void:
	var band := MeshInstance3D.new()
	band.mesh = mesh
	band.material_override = _guard_bands
	band.position = pos
	band.rotation = angles
	band.scale = size
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guard_shell.add_child(band)

func _update_guard(delta: float) -> void:
	guarded = false
	guard_status = ""
	if kind=="silence":
		guarded = state in [State.SPAWNING,State.SEEK,State.WINDUP,State.ACTIVE]
		guard_status = "memory_barrier" if guarded else "exposed"
	elif kind=="witness":
		guarded = state in [State.SPAWNING,State.SEEK,State.WINDUP,State.ACTIVE]
		guard_status = "resonant_shell" if guarded else "exposed"
	elif kind=="cartographer":
		guarded = state!=State.DEAD and not prism_exposed
		guard_status = "meridian_ward" if guarded else "exposed"
	elif kind=="gyrekeeper":
		guarded = state!=State.DEAD and not inertia_exposed
		guard_status = "inertia_ward" if guarded else "exposed"
	elif kind=="orisonwarden":
		guarded=state!=State.DEAD and not orison_exposed
		guard_status="orison_ward" if guarded else "exposed"
	elif kind=="palimpsest":
		guarded=state!=State.DEAD and not palimpsest_exposed
		guard_status="template_ward" if guarded else "exposed"
	elif kind=="rust":
		guarded = state in [State.SPAWNING,State.SEEK,State.WINDUP]
		guard_status = "frontal_bulwark" if guarded else "exposed"
	elif kind=="zero":
		guarded = phase>=2 and state==State.SEEK and _parry_remaining>0.0
		guard_status = "counter_guard" if guarded else ("counter_warning" if _parry_pending else "exposed")
	if not is_instance_valid(_guard_shell):
		return
	# Violet warning braces pulse dimly BEFORE defense becomes effective.
	var announced := kind=="zero" and _parry_pending and state!=State.DEAD
	_guard_shell.visible = guarded or announced
	_guard_flash_time = maxf(0.0,_guard_flash_time-delta)
	if guarded:
		var flash := clampf(_guard_flash_time/0.22,0.0,1.0)
		_guard_fill.albedo_color = Color(_guard_tone.r,_guard_tone.g,_guard_tone.b,lerpf(0.09,0.19,flash))
		var bright := _guard_tone.lerp(Color.WHITE,flash*0.65)
		_guard_bands.albedo_color = Color(bright.r,bright.g,bright.b,0.68+0.24*flash)
		_guard_bands.emission_energy_multiplier = 1.1+0.8*flash
	elif announced:
		_guard_bands.albedo_color = Color(_guard_tone.r,_guard_tone.g,_guard_tone.b,0.30+0.14*sin(_elapsed*14.0))
		_guard_bands.emission_energy_multiplier = 0.65

func _guard_scale(impulse: Vector3) -> float:
	if not guarded:
		return 1.0
	if kind=="witness":return 0.30
	if kind=="cartographer":return 0.16
	if kind=="gyrekeeper":return 0.18
	if kind in ["palimpsest","orisonwarden"]:return 0.0
	if kind=="silence":
		return 0.40
	# Rust and Zero use directional guard. The existing take_damage impulse
	# points away from the attacker; if absent/invalid, use full damage, not
	# opaque invulnerability. Rear and side attacks remain full strength.
	if not impulse.is_finite():
		return 1.0
	var horizontal := _horizontal(impulse)
	if horizontal.length_squared()<0.001:
		return 1.0
	var incoming := -horizontal.normalized()
	var forward := -_horizontal(global_transform.basis.z).normalized()
	if incoming.dot(forward)<0.58:
		return 1.0
	return 0.65 if kind=="rust" else 0.55

func set_prism_exposed(exposed:bool)->void:
	if kind!="cartographer" or state==State.DEAD:return
	prism_exposed=exposed
	_update_guard(0.0)

func set_inertia_exposed(exposed:bool)->void:
	if kind!="gyrekeeper" or state==State.DEAD:return
	inertia_exposed=exposed
	_update_guard(0.0)

func set_orison_exposed(exposed:bool)->void:
	if kind!="orisonwarden" or state==State.DEAD:return
	orison_exposed=exposed;_update_guard(0.0)
func set_palimpsest_exposed(exposed:bool)->void:
	if kind!="palimpsest" or state==State.DEAD:return
	palimpsest_exposed=exposed;_update_guard(0.0)

func _observe_palimpsest_pattern(direction:Vector3,distance:float,dt:float)->void:
	if kind!="palimpsest" or state!=State.SEEK:return
	if distance>18.0 or not _line_of_sight(player.global_position):
		_palimpsest_pattern_time=0.0;_palimpsest_lateral_bias=move_toward(_palimpsest_lateral_bias,0.0,dt);return
	var speed:Variant=player.get("velocity")
	if not speed is Vector3:return
	var lateral:float=speed.dot(direction.cross(Vector3.UP))
	if absf(lateral)>.8:
		_palimpsest_pattern_time=minf(2.0,_palimpsest_pattern_time+dt)
		_palimpsest_lateral_bias=lerpf(_palimpsest_lateral_bias,signf(lateral),clampf(dt*2.2,0.0,1.0))
	else:
		_palimpsest_pattern_time=maxf(0.0,_palimpsest_pattern_time-dt)
		_palimpsest_lateral_bias=move_toward(_palimpsest_lateral_bias,0.0,dt*.65)

func _observe_zero_hit(impulse: Vector3) -> void:
	# Three repeated frontal hits in phase two/three teach Zero a prediction.
	# It never predicts from damage alone, never reflects damage, and always
	# announces the temporary guard BEFORE applying resistance.
	if kind!="zero" or phase<2 or state in [State.SPAWNING,State.PHASE_SHIFT,State.STAGGER,State.DEAD]:
		return
	if _parry_rearm_clock>0.0 or guarded or _parry_pending:
		return
	var horizontal := _horizontal(impulse) if impulse.is_finite() else Vector3.ZERO
	if horizontal.length_squared()<0.001:
		_repeat_count = 0
		return
	var incoming := -horizontal.normalized()
	var local_direction := global_transform.basis.inverse()*incoming
	if local_direction.dot(Vector3.FORWARD)<0.58:
		_repeat_count = 0
		return
	if _repeat_window<=0.0 or _last_repeat_direction.dot(local_direction)<0.80:
		_repeat_count = 0
	_repeat_count += 1
	_repeat_window = 1.8
	_last_repeat_direction = local_direction
	if _repeat_count>=3:
		_parry_pending = true
		_parry_delay = 0.32
		_repeat_count = 0
		_update_guard(0.0)

func _update_prediction(delta: float) -> void:
	_parry_remaining = maxf(0.0,_parry_remaining-delta)
	_parry_rearm_clock = maxf(0.0,_parry_rearm_clock-delta)
	_repeat_window = maxf(0.0,_repeat_window-delta)
	if _parry_pending and state==State.SEEK:
		_parry_delay = maxf(0.0,_parry_delay-delta)
		if _parry_delay<=0.0:
			_parry_pending = false
			_parry_remaining = 0.52
			_parry_rearm_clock = 2.6

func _cancel_prediction() -> void:
	_parry_remaining = 0.0
	_parry_pending = false
	_parry_delay = 0.0
	_repeat_count = 0
	_repeat_window = 0.0

func _make_marker(marker_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.name = marker_name
	marker.mesh = mesh
	marker.material_override = material
	marker.top_level = true
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	marker.hide()
	return marker

func _physics_process(delta: float) -> void:
	if state == State.DEAD or not _initialized or not is_instance_valid(player):
		return
	if bool(player.get_meta("simulation_suspended",false)):return
	if _resolve_cinder_void():return
	# Duration is real simulation seconds. AI clocks and locomotion use a local
	# rate; the physics timestep/gravity/colliders remain global and unchanged.
	echo_exposed_left=maxf(0.0,echo_exposed_left-delta)
	if is_instance_valid(_echo_mark):_echo_mark.visible=echo_exposed_left>0
	var local_rate := slow_factor
	slow_remaining = maxf(0.0,slow_remaining-delta)
	var local_delta := delta*local_rate
	_elapsed += local_delta
	_cooldown = maxf(0.0,_cooldown-local_delta)
	_remaining = maxf(0.0,_remaining-local_delta)
	_update_prediction(local_delta)
	_knockback = _knockback.move_toward(Vector3.ZERO,delta*16.0)
	var desired := Vector3.ZERO
	var toward := _horizontal(player.global_position - global_position)
	var distance := toward.length()
	_update_lod(distance,delta)
	if is_instance_valid(_animation):
		# Pause idle imported skeletal/rigid-joint evaluation beyond the sector
		# encounter radius. Static geometry remains visible; no silhouette LOD pop.
		var should_animate := distance <= 42.0 or state not in [State.SEEK,State.SPAWNING]
		if _animation.active != should_animate:
			_animation.active = should_animate
	if "active" in player and not bool(player.get("active")):
		# Game-over/minimized play: no stale attack lock survives an inactive player.
		if state != State.SPAWNING:
			_cancel_prediction()
			memory_remaining=0.0;_perceived_visible=false;perception_source="none"
			_enter_seek()
			_cooldown = maxf(_cooldown,0.45)
		_apply_movement(Vector3.ZERO,delta)
		_update_guard(delta)
		return
	var direction := toward.normalized() if distance > 0.001 else -global_transform.basis.z
	_observe_palimpsest_pattern(direction,distance,local_delta)
	var next_phase := 3 if health <= max_health*0.23 else (2 if health <= max_health*0.56 else 1)
	if is_boss and next_phase > phase and state != State.SPAWNING:
		phase = next_phase
		_enter_phase_shift()
	if state == State.SPAWNING and _remaining <= 0.0:
		_enter_seek()
	match state:
		State.SEEK:
			desired = _seek(direction,distance,local_delta)
		State.WINDUP:
			_sync_attack_pose()
			_update_telegraph()
			if _remaining <= 0.0:
				_commit_attack()
		State.ACTIVE:
			_sync_attack_pose()
			if attack_style == "charge":
				desired = _attack_direction * float(_attack.get("speed",0.0))
				_try_charge_hit()
			elif attack_style=="sweep":
				_update_sweep()
			elif attack_style=="ringwave":
				_update_ringwave()
			if _remaining <= 0.0:
				_enter_recover()
		State.RECOVER:
			_sync_attack_pose()
			if _remaining <= 0.0:
				_enter_seek()
		State.STAGGER:
			_play_animation("Stagger")
			if _remaining <= 0.0:
				_enter_seek()
		State.PHASE_SHIFT:
			_play_animation("Idle")
			_update_telegraph()
			if _remaining <= 0.0:
				_enter_seek()
		_:
			_play_animation("Idle")
	_apply_movement(desired*local_rate,delta)
	_update_locomotion_presentation(delta,local_rate)
	_update_enemy_footfall(delta)
	if state == State.ACTIVE and attack_style == "charge":
		_try_charge_hit()
		# Charging into architecture ends the dash, not through it.
		for i in get_slide_collision_count():
			var collision := get_slide_collision(i)
			if collision.get_normal().dot(_attack_direction) < -0.52:
				_enter_recover()
				break
	_update_visual(delta)
	_update_impact(delta)
	_update_hurt_feedback(delta)
	if slow_remaining <= 0.0:
		slow_factor = 1.0
	if is_instance_valid(_sweep_voice) and _sweep_voice.playing:
		var rate:=_sweep_voice_rate*slow_factor
		if not is_equal_approx(_sweep_voice.pitch_scale,rate):_sweep_voice.pitch_scale=rate
	if is_instance_valid(_animation) and not _animation_locked:
		_animation.speed_scale = _animation_rate * slow_factor
	_update_chrono()
	_update_guard(delta)

func _seek(direction: Vector3, distance: float, delta: float) -> Vector3:
	if not is_boss:
		return _normal_seek(direction,distance,delta)
	if distance > float(_profile["range"]):
		_clear_corner()
		return Vector3.ZERO
	_face(direction,delta)
	# Cache visibility only for steering. Attack lock and damage checks always
	# receive fresh same-tick geometry validation.
	_visibility_clock -= delta
	if _visibility_clock <= 0.0:
		_visibility_clock = 0.10 + float(decision_seed%6)*0.012
		_cached_visibility = _line_of_sight(player.global_position)
	var visible := _cached_visibility
	var candidate: Dictionary = _select_attack(distance)
	if _cooldown <= 0.0 and not _parry_pending and _parry_remaining<=0.0 and not candidate.is_empty() and _same_floor(player.global_position) and _line_of_sight(player.global_position):
		if _reserve_attack_slot():
			_begin_attack(candidate,direction)
			return Vector3.ZERO
		# Attack arbitration prevents a whole crowd from delivering a burst in the
		# same instant; cooldown after an attack allows later actors a fair turn.
		_cooldown = 0.14 + float(decision_seed%5)*0.037
	var preferred := float(_profile["preferred"])
	var speed := float(_profile["speed"]) * (1.0 + float(phase-1)*0.07)
	var side := Vector3(-direction.z,0,direction.x) * _orbit_sign
	var intended := Vector3.ZERO
	if not visible or distance > preferred+0.9:
		intended = direction
		if kind == "erased" and distance > 3.1:
			intended = (direction + side*(0.2 + 0.14*sin(_elapsed*3.4))).normalized()
	elif distance < preferred-0.6 and kind in ["patrol","silence","captain","witness","tidewarden","cartographer","gyrekeeper","palimpsest"]:
		intended = (-direction + side*0.45).normalized()
	elif kind in ["patrol","silence","captain","zero","witness","tidewarden","cartographer","gyrekeeper","palimpsest"] or not candidate.is_empty():
		intended = (side + direction*0.12).normalized() * 0.55
	elif distance > preferred+0.05:
		intended = direction*0.65
	if intended.length_squared() > 0.01:
		# Stagger sensor sampling: at most three short environment rays per 0.2 s,
		# no per-enemy global neighbor search. Capsule collisions keep actors apart.
		_obstacle_clock -= delta
		if _obstacle_clock <= 0.0:
			_obstacle_clock = 0.19 + float(decision_seed%7)*0.012
			_steer_bias = _wall_avoidance(intended.normalized())
		if _steer_bias.length_squared() > 0.01:
			intended = (intended.normalized()+_steer_bias*0.95).normalized()
		if kind=="orisonwarden":
			intended=_orison_recover_seek(intended,direction,visible,delta)
		else:
			intended=_corner_recover(intended,visible,delta)
	else:
		if kind=="orisonwarden":_reset_orison_recovery()
	return intended*speed

# Sampling rate is staggered and uses the existing bounded LOS/ray budget.
# Hearing is a coarse motion proxy (actual body velocity), not acoustic simulation.
func _normal_perceive(distance:float,delta:float)->void:
	memory_remaining=maxf(0.0,memory_remaining-delta)
	_visibility_clock-=delta
	if _visibility_clock>0.0:return
	_visibility_clock=0.13+float(decision_seed%6)*.012
	perception_samples+=1
	var in_range:=distance<=float(_profile["range"]) and _same_floor(player.global_position)
	_perceived_visible=in_range and _line_of_sight(player.global_position)
	_cached_visibility=_perceived_visible
	var audible:=false
	if in_range and distance<=float(_profile["hearing"]) and player is CharacterBody3D:
		audible=_horizontal(player.get_real_velocity()).length()>2.8
	if _perceived_visible or audible:
		remembered_target=player.global_position
		if not _perceived_visible:
			# Noise indicates a rough sector, never a precision target through cover.
			remembered_target.x=snappedf(remembered_target.x,2.0)
			remembered_target.z=snappedf(remembered_target.z,2.0)
			memory_remaining=float(_profile["memory"])
		perception_source="sight" if _perceived_visible else "movement"
	elif _initial_disturbance and in_range:
		# An initial sector alert is a single clue, not persistent wall vision.
		remembered_target=player.global_position
		memory_remaining=float(_profile["memory"])
		perception_source="initial_alert"
	elif memory_remaining<=0.0:
		perception_source="none"
	else:
		perception_source="memory"
	_initial_disturbance=false

func _normal_patrol(delta:float)->Vector3:
	# Discrete watch points around authored spawn, rather than always circling player.
	var home_offset:=_horizontal(_home-global_position)
	if home_offset.length()>float(_profile["patrol_radius"])+1.2:
		tactical_intent="return"
		_tactical_goal=_home
		return home_offset.normalized()*.60
	var angle:=float(_patrol_index%4)*PI*.5+float(decision_seed%9)*.21
	_tactical_goal=_home+Vector3(cos(angle),0,sin(angle))*float(_profile["patrol_radius"])
	var offset:=_horizontal(_tactical_goal-global_position)
	if offset.length()<.55 or _patrol_wait>0.0:
		tactical_intent="watch"
		_patrol_wait-=delta
		if _patrol_wait<=0.0 and offset.length()<.55:
			_patrol_index+=1;_patrol_wait=.7
		return Vector3.ZERO
	if _horizontal(get_real_velocity()).length()<.10:
		_patrol_blocked+=delta
		if _patrol_blocked>.5:
			_patrol_index+=1;_patrol_wait=.55;_patrol_blocked=0.0
	else:_patrol_blocked=0.0
	tactical_intent="patrol"
	return offset.normalized()*float(_profile["patrol_speed"])

func _normal_seek(direction:Vector3,distance:float,delta:float)->Vector3:
	# Beyond the existing animation radius, idle enemies do not consume patrol
	# probes or corner searches. An active clue is allowed its finite expiry.
	if distance>42.0 and memory_remaining<=0.0:
		tactical_intent="dormant";perception_source="none"
		_perceived_visible=false;_cached_visibility=false;_initial_disturbance=false
		return Vector3.ZERO
	_normal_perceive(distance,delta)
	var intended:=Vector3.ZERO
	var speed:=float(_profile["speed"])
	var candidate:Dictionary={}
	var active_target:=_perceived_visible or memory_remaining>0.0
	if not active_target:
		_clear_corner()
		intended=_normal_patrol(delta)
	elif not _perceived_visible:
		_tactical_goal=remembered_target
		var offset:=_horizontal(remembered_target-global_position)
		tactical_intent="investigate"
		if offset.length()>.65:
			var remembered_dir:=offset.normalized()
			_face(remembered_dir,delta)
			intended=remembered_dir
			if kind=="erased" and offset.length()>3.1:
				var flank:=Vector3(-remembered_dir.z,0,remembered_dir.x)*_orbit_sign
				intended=(remembered_dir+flank*.35).normalized()
		else:
			tactical_intent="search"
			_face((-global_transform.basis.z).rotated(Vector3.UP,_orbit_sign*.8),delta)
	else:
		_tactical_goal=player.global_position
		_face(direction,delta)
		candidate=_select_attack(distance)
		var side:=Vector3(-direction.z,0,direction.x)*_orbit_sign
		_post_attack_left=maxf(0.0,_post_attack_left-delta)
		if _cooldown<=0.0 and _post_attack_left<=0.0 and not candidate.is_empty() and _same_floor(player.global_position) and _line_of_sight(player.global_position):
			if _reserve_attack_slot():
				tactical_intent="commit_%s"%str(candidate["style"])
				_begin_attack(candidate,direction)
				return Vector3.ZERO
			_cooldown=.18+float(decision_seed%5)*.037
		var preferred:=float(_profile["preferred"])
		if _profile["role"]=="observer":
			if distance<preferred-1.0 or (_post_attack_left>0.0 and distance<preferred+1.0):
				tactical_intent="withdraw"
				intended=(-direction+side*.65).normalized()*.84
			elif distance>preferred+1.25:
				tactical_intent="approach"
				intended=direction*.83
			else:
				tactical_intent="screen"
				intended=side*.50
		elif _profile["role"]=="flanker":
			if distance>3.1:
				tactical_intent="flank"
				intended=(direction+side*.57).normalized()
			elif distance>preferred+.18:
				tactical_intent="close"
				intended=direction*.82
			else:
				tactical_intent="pressure"
				intended=side*.50
		else:
			# Hound gives a missed lunge space to reset, rather than grinding the player capsule.
			if _post_attack_left>0.0 and not _last_attack_hit and distance<preferred+1.4:
				tactical_intent="reset_charge"
				intended=(-direction+side*.75).normalized()*.75
			elif distance>preferred+1.0:
				tactical_intent="stalk"
				intended=(direction+side*.22).normalized()
			else:
				tactical_intent="circle"
				intended=(side+direction*clampf((distance-preferred)*.35,-.45,.45)).normalized()*.56
	if intended.length_squared()>.01:
		_obstacle_clock-=delta
		if _obstacle_clock<=0.0:
			_obstacle_clock=.19+float(decision_seed%7)*.012
			_steer_bias=_wall_avoidance(intended.normalized())
			if not active_target and not _cinder_edges:
				var patrol_probe:=intended.normalized()
				if _steer_bias.length_squared()>.01:patrol_probe=(patrol_probe+_steer_bias*.95).normalized()
				_patrol_safe=_cinder_floor_support(global_position+patrol_probe*(float(_profile["radius"])+.45))
		if not active_target and not _cinder_edges and not _patrol_safe:return Vector3.ZERO
		if _steer_bias.length_squared()>.01:
			intended=(intended.normalized()+_steer_bias*.95).normalized()*intended.length()
		if active_target:intended=_corner_recover(intended,_perceived_visible,delta)
		if not active_target:_face(intended.normalized(),delta)
	return intended*speed

# Concurrency gates count only active locks targeting the same player.
# A boss may join an existing normal pair, but normals reserve at most two slots.
func _reserve_attack_slot() -> bool:
	if is_in_group("enemy_attackers"):
		return true
	var normal_locks := 0
	var boss_locks := 0
	for attacker: Node in get_tree().get_nodes_in_group("enemy_attackers"):
		if not is_instance_valid(attacker) or attacker == self:
			continue
		if attacker is ScrapEnemy and attacker.player == player:
			if attacker.is_boss:
				boss_locks += 1
			else:
				normal_locks += 1
	if is_boss:
		if boss_locks >= 1:
			return false
	elif normal_locks >= (1 if boss_locks > 0 else 2):
		return false
	add_to_group("enemy_attackers")
	return true

func _release_attack_slot() -> void:
	if is_in_group("enemy_attackers"):
		remove_from_group("enemy_attackers")

func _select_attack(distance: float) -> Dictionary:
	var available: Array = _profile["attacks"]
	# Phase changes select a new pattern without removing the original dodge windows.
	var order: Array = []
	if kind == "beast":
		order = [1,0] if distance <= 2.5 else [0,1]
	elif is_boss and phase >= 2:
		var index := (_attack_number+phase-1)%available.size()
		for offset in available.size():
			order.append((index+offset)%available.size())
	else:
		order = [0,1] if kind in ["tidewarden","cartographer","gyrekeeper","palimpsest"] else [0]
	if kind=="tidewarden" and phase>=2 and distance<3.8:order=[2,0,1,3]
	elif kind in ["cartographer","gyrekeeper","palimpsest"] and phase>=2 and distance<3.8:order=[2,0,1]
	elif phase >= 2 and kind in ["silence","captain","witness","tidewarden"] and distance < 3.8:
		order = [1,0,2] if kind in ["captain","witness","tidewarden"] else [1,0]
	# Bosses in phase one deliberately keep their signature move.
	for index: int in order:
		if index >= available.size():
			continue
		var entry: Dictionary = available[index]
		if distance <= float(entry["reach"]):
			return entry
	return {}

func _begin_attack(candidate: Dictionary, direction: Vector3) -> void:
	_end_generic_warning()
	_parry_remaining = 0.0
	_attack = candidate.duplicate(true)
	attack_style = String(_attack["style"])
	_attack_direction = direction.normalized() if direction.length_squared() > 0.01 else Vector3.FORWARD
	_locked_target = player.global_position
	_locked_target.y = _ground_y(_locked_target)
	_attack_origin = global_position
	_attack_origin.y = _ground_y(global_position)
	_hit_committed = false
	_attack_number += 1
	if attack_style=="sweep":
		_sweep_sign=1.0 if _attack_number%2==1 else -1.0
		# Learn only an established lateral trend before commitment; the
		# telegraph and entire sweep retain that one selected direction.
		if kind=="palimpsest" and _palimpsest_pattern_time>.65 and absf(_palimpsest_lateral_bias)>.55:
			_sweep_sign=signf(_palimpsest_lateral_bias)
		_sweep_prev_angle=-SWEEP_HALF*_sweep_sign
	_remaining = float(_attack["windup"]) * (0.96 if phase == 3 else 1.0)
	state = State.WINDUP
	_set_attack_pose(0.0)
	_face(_attack_direction,1.0)
	_update_telegraph()
	if attack_style=="sweep":_play_tide_voice(PALIMPSEST_WARN_AUDIO if kind=="palimpsest" else TIDE_CHARGE_AUDIO,_remaining)
	if attack_style=="ringwave":_play_tide_voice(ORISON_WARN_AUDIO if kind=="orisonwarden" else MERIDIAN_WARNING_AUDIO,_remaining)
	if attack_style=="piston":_play_tide_voice(GYRE_WARNING_AUDIO,_remaining)
	if attack_style in ["melee","pulse","charge","shock"]:
		_generic_warning_active=true
		attack_warning_started.emit(attack_style,global_position+Vector3.UP*float(_profile["height"])*.63,get_instance_id())

func _play_tide_voice(path:String,duration:float)->void:
	if not is_instance_valid(_sweep_voice):return
	var stream:=load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream==null:return
	_sweep_voice.stop()
	_sweep_voice.stream=stream
	_sweep_voice_rate=stream.get_length()/maxf(.01,duration)
	_sweep_voice.pitch_scale=_sweep_voice_rate*slow_factor
	_sweep_voice.play()

func _piston_length()->float:
	var maximum:=float(_attack.get("reach",16.2))
	var start:=_attack_origin+Vector3.UP*.48
	var finish:=start+_attack_direction*maximum
	var q:=PhysicsRayQueryParameters3D.create(start,finish,1,[get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	return minf(maximum,start.distance_to(hit.position)) if not hit.is_empty() else maximum

func _commit_piston()->void:
	state=State.ACTIVE;_remaining=.22
	var length:=_piston_length();var half_width:=float(_attack["radius"])
	var end:=_attack_origin+_attack_direction*length;end.y=_ground_y(end)
	_show_ground_area(_lane,half_width,length,Color("#ffc56e"),.90)
	_show_line(_attack_origin+Vector3.UP*.45,end+Vector3.UP*.45)
	_play_tide_voice(GYRE_PISTON_AUDIO,.22)
	if not is_instance_valid(player):return
	var offset:=_horizontal(player.global_position-_attack_origin)
	var along:=offset.dot(_attack_direction)
	var lateral:float=(offset-_attack_direction*along).length()
	if along>=0.0 and along<=length and lateral<=half_width and _same_floor(player.global_position) and _line_of_sight(player.global_position):_deal_damage()

func _commit_attack() -> void:
	_clear_telegraph()
	_set_attack_pose(0.5)
	if attack_style=="piston":_commit_piston();return
	if attack_style=="sweep":
		state=State.ACTIVE;_remaining=float(_attack.get("active",1.05));_play_tide_voice(PALIMPSEST_SWEEP_AUDIO if kind=="palimpsest" else TIDE_SWEEP_AUDIO,_remaining);_update_sweep();return
	if attack_style=="ringwave":
		state=State.ACTIVE;_remaining=float(_attack.get("active",1.75))
		_play_tide_voice(ORISON_RING_AUDIO if kind=="orisonwarden" else MERIDIAN_RING_AUDIO,_remaining)
		_begin_ringwave()
		return
	if attack_style == "charge":
		state = State.ACTIVE
		_remaining = float(_attack.get("active",0.55))
		_show_impact(global_position,float(_attack["radius"]),0.20)
		return
	state = State.ACTIVE
	_remaining = 0.14
	var center := _attack_origin
	if attack_style == "pulse":
		center = _locked_target
	elif attack_style == "melee":
		center += _attack_direction*float(_attack["reach"])*0.55
	_show_impact(center,float(_attack["radius"]),0.32)
	var hit := false
	var player_pos := player.global_position
	var offset := _horizontal(player_pos - global_position)
	if attack_style == "pulse":
		# A marked target position is fixed before the effect, not tracked.
		hit = _horizontal(player_pos-_locked_target).length() <= float(_attack["radius"])
		hit = hit and _horizontal(player_pos-global_position).length() <= float(_attack["reach"])+1.1
	elif attack_style == "shock":
		hit = _horizontal(player_pos-_attack_origin).length() <= float(_attack["radius"])
	else:
		hit = offset.length() <= float(_attack["reach"]) and (offset.length() < 0.2 or offset.normalized().dot(_attack_direction) >= 0.60)
	if hit and _same_floor(player_pos) and _line_of_sight(player_pos):
		_deal_damage()
	if attack_style == "pulse":
		_show_line(global_position+Vector3.UP*float(_profile["height"])*0.65,_locked_target+Vector3.UP*0.10)
		_guide.visible = true

## An original committed angular sweep: warning cone and moving beam share
## the same locked origin, direction, reach and half-angle. A physical wall
## or forged cover blocks both the beam appearance and actual damage.
func _update_sweep()->void:
	if state!=State.ACTIVE or attack_style!="sweep":return
	var span:=float(_attack.get("reach",15.5))
	var active:=maxf(.01,float(_attack.get("active",1.05)))
	var t:=clampf(1.0-_remaining/active,0.0,1.0)
	var angle:=lerpf(-SWEEP_HALF,SWEEP_HALF,t)*_sweep_sign
	var direction:=_attack_direction.rotated(Vector3.UP,angle)
	var origin:=_attack_origin+Vector3.UP*(float(_profile["height"])*.63-.075)
	var end:=origin+direction*span
	var q:=PhysicsRayQueryParameters3D.create(origin,end,ENVIRONMENT,[get_rid()])
	q.collide_with_areas=false
	var wall:=get_world_3d().direct_space_state.intersect_ray(q)
	if not wall.is_empty():end=wall.position
	_guide_mat.albedo_color=Color(.41,.93,.82,.30);_guide_mat.emission=Color("#a0efe0")
	var length:=origin.distance_to(end)
	if length>.035:
		var alignment:=Basis(Quaternion(Vector3.UP,origin.direction_to(end)))
		_guide.global_transform=Transform3D(alignment*Basis.from_scale(Vector3(float(_attack["radius"])/.034,length,float(_attack["radius"])/.034)),(origin+end)*.5)
		_guide.visible=true
		if is_instance_valid(_sweep_core):
			_sweep_core.global_transform=Transform3D(alignment*Basis.from_scale(Vector3(2.2,length,2.2)),(origin+end)*.5);_sweep_core.visible=true
	else:
		_guide.hide()
		if is_instance_valid(_sweep_core):_sweep_core.hide()
	# Include the swept angular interval rather than one instantaneous ray:
	# a lower simulation/input frame rate cannot skip its contact window.
	if not _hit_committed and is_instance_valid(player):
		var offset:=_horizontal(player.global_position-_attack_origin)
		var distance:=offset.length()
		if distance<=span+.12 and absf(player.global_position.y-_attack_origin.y)<=1.45 and not _environment_ray(origin,(player.global_position if is_boss else _corner_target)+Vector3.UP*.78):
			var player_angle:=_attack_direction.signed_angle_to(offset.normalized(),Vector3.UP) if distance>.10 else angle
			var tolerance:=asin(clampf(float(_attack["radius"])/maxf(distance,.10),0.0,1.0))
			if player_angle>=minf(angle,_sweep_prev_angle)-tolerance and player_angle<=maxf(angle,_sweep_prev_angle)+tolerance and absf(player_angle)<=SWEEP_HALF+tolerance:
				_deal_damage()
	_sweep_prev_angle=angle

## Fixed-origin expanding band. One visual surface, 48 statically clipped
## angular sectors; the moving player's actual swept distance is tested every
## physics tick. No per-frame scene nodes or multi-hit overlap.
func _begin_ringwave()->void:
	_ringwave_radius=RING_START
	_ringwave_player_distance=_horizontal(player.global_position-_attack_origin).length()
	_ringwave_occlusion.resize(RING_SEGMENTS)
	var origin:=_attack_origin+Vector3.UP*.20
	var reach:=float(_attack["reach"])+1.0
	for i in range(RING_SEGMENTS):
		var a:=TAU*float(i)/float(RING_SEGMENTS)
		var dir:=Vector3(cos(a),0,sin(a))
		var q:=PhysicsRayQueryParameters3D.create(origin,origin+dir*reach,ENVIRONMENT,[get_rid()])
		q.collide_with_areas=false
		var hit:=get_world_3d().direct_space_state.intersect_ray(q)
		_ringwave_occlusion[i]=origin.distance_to(hit.position) if not hit.is_empty() else reach
	_ringwave.global_transform=Transform3D(Basis.IDENTITY,_attack_origin)
	_update_ringwave()

func _update_ringwave()->void:
	if state!=State.ACTIVE or attack_style!="ringwave" or not is_instance_valid(_ringwave):return
	var duration:=maxf(.01,float(_attack.get("active",1.75)))
	var radius:=lerpf(RING_START,float(_attack["reach"]),clampf(1.0-_remaining/duration,0.0,1.0))
	var half_width:=float(_attack["radius"])
	var inner:=maxf(.025,radius-half_width)
	var outer:=radius+half_width
	_ringwave_mesh.clear_surfaces()
	var have_geometry:=false
	for i in range(RING_SEGMENTS):
		var j:=(i+1)%RING_SEGMENTS
		if minf(_ringwave_occlusion[i],_ringwave_occlusion[j])>inner+.01:have_geometry=true;break
	if have_geometry:
		_ringwave_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(RING_SEGMENTS):
			var j:=(i+1)%RING_SEGMENTS
			var aa:=TAU*float(i)/float(RING_SEGMENTS);var ab:=TAU*float(j)/float(RING_SEGMENTS)
			var da:=Vector3(cos(aa),0,sin(aa));var db:=Vector3(cos(ab),0,sin(ab))
			var edge_a:=minf(outer,_ringwave_occlusion[i]);var edge_b:=minf(outer,_ringwave_occlusion[j])
			if minf(edge_a,edge_b)<=inner+.01:continue
			# One blended surface with a brighter advancing lip and a softer wake.
			var stops:=[0.0,.30,.80,1.0]
			var shades:=[Color(.38,.20,.63,.12),Color(.70,.42,.96,.40),Color(.96,.78,1.0,.86),Color(.62,.86,1.0,.24)]
			for band in range(3):
				var a0:=da*lerpf(inner,edge_a,stops[band]);var a1:=da*lerpf(inner,edge_a,stops[band+1])
				var b0:=db*lerpf(inner,edge_b,stops[band]);var b1:=db*lerpf(inner,edge_b,stops[band+1])
				var points:=[a0,a1,b1,a0,b1,b0]
				var colors:=[shades[band],shades[band+1],shades[band+1],shades[band],shades[band+1],shades[band]]
				for k in range(6):
					_ringwave_mesh.surface_set_normal(Vector3.UP)
					_ringwave_mesh.surface_set_color(colors[k])
					_ringwave_mesh.surface_add_vertex(points[k]+Vector3.UP*.07)
		_ringwave_mesh.surface_end()
	_ringwave.visible=have_geometry
	var player_distance:=_horizontal(player.global_position-_attack_origin).length()
	var prev_signed:=_ringwave_player_distance-_ringwave_radius
	var signed:=player_distance-radius
	var crossed:=prev_signed*signed<=0.0 or minf(absf(prev_signed),absf(signed))<=half_width+.36
	if not _hit_committed and crossed and player_distance<=float(_attack["reach"])+half_width+.36 and absf(player.global_position.y-_attack_origin.y)<=.90:
		if not _environment_ray(_attack_origin+Vector3.UP*.20,player.global_position+Vector3.UP*.25):_deal_damage()
	_ringwave_radius=radius
	_ringwave_player_distance=player_distance

func _try_charge_hit() -> void:
	if _hit_committed or state != State.ACTIVE or attack_style != "charge":
		return
	var offset := _horizontal(player.global_position-global_position)
	var reach := float(_attack["radius"]) + 0.20
	if offset.length() <= reach and (offset.length() <= 0.15 or offset.normalized().dot(_attack_direction)>=0.20) and _same_floor(player.global_position) and _line_of_sight(player.global_position):
		_deal_damage()

func _deal_damage() -> void:
	if _hit_committed or not is_instance_valid(player):
		return
	_hit_committed = true
	if player.has_method("take_damage"):
		var amount := float(_attack["damage"]) * clampf(difficulty,0.68,1.55) * (1.0 + float(phase-1)*0.06)
		player.call("take_damage", amount, global_position)

func _enter_seek() -> void:
	_reset_orison_recovery()
	_clear_corner()
	_release_attack_slot()
	_parry_remaining = 0.0
	state = State.SEEK
	_remaining = 0.0
	_attack.clear()
	attack_style = ""
	_clear_telegraph()

func _enter_recover() -> void:
	if state != State.ACTIVE:
		return
	_release_attack_slot()
	_last_attack_hit=_hit_committed
	_post_attack_left=.75 if kind=="beast" else (.4 if kind=="patrol" else 0.0)
	state = State.RECOVER
	_remaining = float(_attack.get("recover",0.8))
	_cooldown = float(_profile["cooldown"])*(0.82 if phase==3 else (0.88 if phase==2 else 1.0)) + _remaining
	_clear_telegraph()

func _enter_phase_shift() -> void:
	_cancel_prediction()
	_release_attack_slot()
	state = State.PHASE_SHIFT
	_remaining = 0.85
	_cooldown = 1.18
	_attack.clear()
	attack_style = "phase_shift"
	_attack_origin = global_position
	_attack_origin.y = _ground_y(global_position)
	_hit_committed = true
	_clear_telegraph()

## Cinder has actual unsupported trenches. Its opt-in enemy policy avoids
## voluntary movement over unsupported edges while preserving real collisions
## and physical knockback for normal foes.
var _cinder_edges:=false
var _cinder_recovery_world:=Vector3.ZERO
var _cinder_gap_ranges:Array[Vector2]=[]

func set_cinder_edge_policy(enabled:bool,recovery_world:Vector3,gaps:Array[Vector2])->void:
	_cinder_edges=enabled and not gaps.is_empty()
	_cinder_recovery_world=recovery_world
	_cinder_gap_ranges=gaps.duplicate()

func _cinder_near_gap(p:Vector3,reach:float)->bool:
	for gap:Vector2 in _cinder_gap_ranges:
		if p.z+reach>=gap.x and p.z-reach<=gap.y:return true
	return false

func _cinder_floor_support(at:Vector3)->bool:
	if not is_inside_tree():return false
	var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.85,at-Vector3.UP*.95,ENVIRONMENT,[get_rid()])
	q.collide_with_areas=false
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and hit.normal.y>.64 and absf(float(hit.position.y)-at.y)<.48

func _cinder_ground_motion(wanted:Vector3,acceleration:float)->Vector3:
	if not _cinder_edges or not is_on_floor() or wanted.length_squared()<.01:return wanted
	var dir:=_horizontal(wanted).normalized()
	var speed:=maxf(_horizontal(velocity).length(),_horizontal(wanted).length())
	var reach:=float(_profile["radius"])+.22+speed*.10+speed*speed/(2.0*maxf(acceleration,1.0))
	if not _cinder_near_gap(global_position,reach):return wanted
	if _cinder_floor_support(global_position+dir*reach):return wanted
	# Keep the tangential component only when physically supported.
	var tangent:=Vector3(wanted.x,0,0)
	if absf(tangent.x)>.05 and _cinder_floor_support(global_position+tangent.normalized()*reach):return tangent
	return Vector3.ZERO

func _resolve_cinder_void()->bool:
	if not _cinder_edges or global_position.y>=-8.0:return false
	_cancel_prediction();_release_attack_slot();_clear_telegraph()
	velocity=Vector3.ZERO;_knockback=Vector3.ZERO
	if is_boss:
		# Explicit NPC-only recovery below the abyss, not an automatic victory.
		# Health, guard, progression retain their real values.
		if _cinder_floor_support(_cinder_recovery_world):
			global_position=_cinder_recovery_world
			_enter_seek()
			_cooldown=maxf(_cooldown,.55)
			cinder_void_resolution.emit(self,"boss_recovered")
		else:
			set_physics_process(false)
			cinder_void_resolution.emit(self,"boss_recovery_blocked")
		return true
	# Foes lost to the void leave no loot or story credit.
	state=State.DEAD
	remove_from_group("enemy")
	if is_instance_valid(_collider):_collider.set_deferred("disabled",true)
	set_deferred("collision_layer",0);set_deferred("collision_mask",0)
	set_physics_process(false)
	cinder_void_resolution.emit(self,"normal_void")
	queue_free()
	return true

func _apply_movement(desired: Vector3, delta: float) -> void:
	var acceleration := 12.0 if state != State.ACTIVE else 34.0
	var motion := desired + _knockback
	if _cinder_edges:
		motion = _cinder_ground_motion(motion,acceleration) if is_boss else _cinder_ground_motion(desired,acceleration)+_knockback
	velocity.x = move_toward(velocity.x,motion.x,delta*acceleration)
	velocity.z = move_toward(velocity.z,motion.z,delta*acceleration)
	if is_on_floor():
		velocity.y = minf(velocity.y,0.0)
	else:
		velocity.y -= GRAVITY*delta
	velocity.y = maxf(velocity.y,-22.0)
	move_and_slide()

## The Listener has a much wider capsule than a regular foe. At a cover
## corner a center ray can pick a direction which never moves its actual body.
## Only after observed no-progress while occluded, find a short clear escape
## using the engine's real swept body collision. Never reposition the actor,
## alter damage, or bypass the original line-of-sight attack gate.
func _reset_orison_recovery()->void:
	_orison_stall=0.0;_orison_recovery_left=0.0;_orison_recovery_dir=Vector3.ZERO

func _orison_recover_seek(intended:Vector3,toward:Vector3,visible:bool,dt:float)->Vector3:
	if visible or not orison_exposed or not is_on_floor():
		_reset_orison_recovery();return intended
	if _orison_recovery_left>0.0:
		_orison_recovery_left=maxf(0.0,_orison_recovery_left-dt)
		return _orison_recovery_dir
	var actual:=get_position_delta();actual.y=0.0
	if actual.length_squared()>pow(maxf(.001,dt*.15),2.0):
		_orison_stall=0.0;return intended
	_orison_stall+=dt
	if _orison_stall<.35:return intended
	_orison_stall=0.0
	var heading:=Vector3.ZERO
	# Try a comfortable escape distance first. Shorter recovery is reserved
	# for tight corners, and commits only for a correspondingly short time.
	for span:float in [1.18,.43]:
		var best:=-INF
		for angle:float in [0.0,.785398,-.785398,1.570796,-1.570796,2.356194,-2.356194,PI]:
			var candidate:=toward.rotated(Vector3.UP,angle).normalized()
			if test_move(global_transform,candidate*span):continue
			var eye:=global_position+candidate*span+Vector3.UP*1.65
			var clear:bool=not _environment_ray(eye,player.global_position+Vector3.UP*.78)
			var score:=candidate.dot(toward)+(0.8 if clear else 0.0)
			if score>best:best=score;heading=candidate
		if heading.length_squared()>.5:
			_orison_recovery_dir=heading;_orison_recovery_left=.43 if span>1.0 else .15
			_steer_bias=Vector3.ZERO;_obstacle_clock=0.0;orison_recoveries+=1
			return heading
	return intended

func _clear_corner()->void:
	_corner_watch=0.0
	_corner_retry=0.0
	_corner_open.clear()
	_corner_parent.clear()
	_corner_cost.clear()
	_corner_closed.clear()
	_corner_path.clear()
	_corner_progress=0.0
	_corner_last_distance=INF

func _corner_point(key:Vector2i)->Vector3:
	return _corner_origin+Vector3(key.x*CORNER_STEP,0,key.y*CORNER_STEP)

func _corner_start()->void:
	_corner_origin=global_position
	_corner_target=player.global_position if is_boss else _tactical_goal
	_corner_open.assign([Vector2i.ZERO])
	_corner_parent.clear()
	_corner_cost={Vector2i.ZERO:0.0}
	_corner_closed.clear()
	corner_searches+=1

func _corner_search()->void:
	var tick:=Engine.get_physics_frames()
	if tick!=_corner_budget_frame:
		_corner_budget_frame=tick;_corner_budget_left=CORNER_FRAME_EXPANSIONS
	if _corner_budget_left<=0:return
	_corner_budget_left-=1
	# Expand at most one grid cell per tick, each with <=8 real body sweeps.
	# The route is local and transient; no persistent navigation mesh required.
	if _corner_open.is_empty() or _corner_closed.size()>=CORNER_LIMIT:
		_corner_open.clear();_corner_retry=1.4;return
	var best:=0
	var best_score:=INF
	for j in _corner_open.size():
		var key:=_corner_open[j]
		var score:float=float(_corner_cost[key])+_corner_point(key).distance_to(_corner_target)*.8
		if score<best_score:best=j;best_score=score
	var key:=_corner_open[best];_corner_open.remove_at(best)
	if _corner_closed.has(key):return
	_corner_closed[key]=true
	var pos:=_corner_point(key)
	if key!=Vector2i.ZERO and not _environment_ray(pos+Vector3.UP*clampf(float(_profile["height"])*.63,.52,1.75),(player.global_position if is_boss else _corner_target)+Vector3.UP*.78):
		var route:Array[Vector3]=[]
		var at:=key
		while at!=Vector2i.ZERO:
			route.push_front(_corner_point(at))
			at=_corner_parent[at]
		_corner_path=route;_corner_open.clear();_corner_last_distance=INF;return
	var pose:=global_transform;pose.origin=pos
	for j in CORNER_DIRS.size():
		var dir:Vector2i=CORNER_DIRS[j if _orbit_sign>0 else CORNER_DIRS.size()-1-j]
		var next:Vector2i=key+dir
		if maxi(absi(next.x),absi(next.y))>7 or _corner_closed.has(next):continue
		var to:=_corner_point(next)
		var motion:=to-pos
		var cost:float=float(_corner_cost[key])+motion.length()
		if _corner_cost.has(next) and cost>=float(_corner_cost[next]):continue
		corner_sweeps+=1
		if test_move(pose,motion,null,safe_margin):continue
		# Support the full segment at regular intervals, not just the endpoint.
		if not _corner_supported_segment(pos,motion):continue
		_corner_parent[next]=key;_corner_cost[next]=cost
		if not _corner_open.has(next):_corner_open.append(next)
	# The frontier may run dry during the final expansion, before the next tick.
	# Apply failure backoff here as well as the expansion-limit exit.
	if _corner_open.is_empty():_corner_retry=1.4

func _corner_supported_segment(from:Vector3,motion:Vector3)->bool:
	# Spacing below 0.5m keeps probes conservative on the authored terrain.
	var steps:=maxi(1,ceili(motion.length()/.45))
	for i in range(1,steps+1):
		if not _cinder_floor_support(from+motion*float(i)/float(steps)):return false
	return true

func _corner_recover(intended:Vector3,visible:bool,dt:float)->Vector3:
	if visible or _cinder_edges:
		if _corner_watch>0.0 or _corner_retry>0.0 or not _corner_open.is_empty() or not _corner_closed.is_empty() or not _corner_path.is_empty():_clear_corner()
		return intended
	if not is_on_floor():
		# A brief physics contact loss must not reset a failed-search backoff.
		if not _corner_open.is_empty() or not _corner_path.is_empty():
			_clear_corner();_corner_retry=1.4
		_corner_watch=0.0
		return intended
	if not _corner_path.is_empty():
		var offset:=_horizontal(_corner_path[0]-global_position)
		var dist:=offset.length()
		if dist<.24:
			_corner_path.pop_front();_corner_last_distance=INF;_corner_progress=0.0
			if _corner_path.is_empty():return intended
			offset=_horizontal(_corner_path[0]-global_position);dist=offset.length()
		if dist<_corner_last_distance-.04:
			_corner_last_distance=dist;_corner_progress=0.0
		else:_corner_progress+=dt
		if _corner_progress>.55:
			_clear_corner();_corner_retry=.7;return intended
		return offset.normalized()
	if not _corner_open.is_empty():
		# A moving target can make a stale plan counterproductive.
		if _horizontal((player.global_position if is_boss else _tactical_goal)-_corner_target).length()>2.5:
			_clear_corner();return intended
		_corner_search()
		return Vector3.ZERO
	if _corner_retry>0.0:
		_corner_retry=maxf(0.0,_corner_retry-dt);return intended
	if _corner_watch<=0.0:_corner_anchor=global_position
	_corner_watch+=dt
	if _horizontal(global_position-_corner_anchor).length()>.20:
		_corner_watch=0.0;return intended
	if _corner_watch>=.55:
		_corner_watch=0.0;_corner_start()
	return intended


func _wall_avoidance(direction: Vector3) -> Vector3:
	if not is_inside_tree() or not get_world_3d():
		return Vector3.ZERO
	var origin := global_position+Vector3.UP*minf(0.60,float(_profile["height"])*0.42)
	var span := float(_profile["radius"])+1.1
	if not _environment_ray(origin,origin+direction*span):
		return Vector3.ZERO
	var left := direction.rotated(Vector3.UP,0.92)
	var right := direction.rotated(Vector3.UP,-0.92)
	var left_hit := _environment_ray(origin,origin+left*span)
	var right_hit := _environment_ray(origin,origin+right*span)
	if not left_hit and right_hit:
		return left
	if not right_hit and left_hit:
		return right
	return left if _orbit_sign < 0.0 else right

func _environment_ray(a: Vector3, b: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(a,b,ENVIRONMENT,[get_rid()])
	query.collide_with_areas = false
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _line_of_sight(target: Vector3) -> bool:
	if not is_inside_tree() or not get_world_3d():
		return false
	var from := global_position+Vector3.UP*clampf(float(_profile["height"])*0.63,0.52,1.75)
	var to := target+Vector3.UP*0.78
	return not _environment_ray(from,to)

func _same_floor(target: Vector3) -> bool:
	return absf(target.y-global_position.y) <= 1.45

func _ground_y(at: Vector3) -> float:
	if not is_inside_tree() or not get_world_3d():
		return at.y+0.08
	var q := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.8,at-Vector3.UP*3.0,ENVIRONMENT,[get_rid()])
	q.collide_with_areas = false
	var result := get_world_3d().direct_space_state.intersect_ray(q)
	if not result.is_empty():
		var surface: Vector3 = result["position"]
		var normal: Vector3 = result["normal"]
		if normal.y > 0.45:
			return surface.y+0.075
	return at.y+0.075

func _horizontal(v: Vector3) -> Vector3:
	return Vector3(v.x,0.0,v.z)

func _face(direction: Vector3, delta: float) -> void:
	if direction.length_squared() > 0.001:
		var goal := atan2(-direction.x,-direction.z)
		rotation.y = lerp_angle(rotation.y,goal,clampf(delta*float(_profile["turn"]),0.0,1.0))

func _end_generic_warning()->void:
	if not _generic_warning_active:return
	_generic_warning_active=false
	attack_warning_ended.emit(get_instance_id())

func _exit_tree()->void:
	_end_generic_warning()

func _clear_telegraph() -> void:
	_end_generic_warning()
	if is_instance_valid(_sweep_voice):_sweep_voice.stop()
	if is_instance_valid(_ring):
		_ring.hide()
	if is_instance_valid(_guide):
		_guide.hide()
		if is_instance_valid(_sweep_core):_sweep_core.hide()
	if is_instance_valid(_ringwave):_ringwave.hide()
	if is_instance_valid(_cone):
		_cone.hide()
	if is_instance_valid(_lane):
		_lane.hide()
	if is_instance_valid(_light):
		_light.hide()

func _update_telegraph() -> void:
	if not is_instance_valid(_ring):
		return
	_light.show()
	if state == State.PHASE_SHIFT:
		var wave := 1.5 + (1.0-_remaining/0.85)*3.5
		_set_ring(_attack_origin,wave,Color("#b5cfff"),0.64)
		_guide.hide()
		_light_mat.albedo_color = Color("#b5cfff")
		return
	var duration := maxf(0.01,float(_attack["windup"]))
	var progress := clampf(1.0-_remaining/duration,0.0,1.0)
	var tone: Color = _profile["telegraph"]
	var alpha := 0.62 + 0.28*progress
	_guide_mat.albedo_color=Color(tone.r,tone.g,tone.b,.82);_guide_mat.emission=tone
	var radius := float(_attack["radius"])
	var center := _attack_origin
	if attack_style == "pulse":
		center = _locked_target
		_set_ring(center,radius,tone,alpha)
		_show_line(global_position+Vector3.UP*float(_profile["height"])*0.67,center+Vector3.UP*0.1)
	elif attack_style == "shock":
		_set_ring(center,radius,tone,alpha)
		_guide.hide()
	elif attack_style=="ringwave":
		# Show the committed outer reach before the moving band appears.
		_set_ring(center,float(_attack["reach"]),tone,alpha*.72)
		_guide.hide()
	elif attack_style=="piston":
		if _lane.mesh!=_shared_piston_lane_mesh:_lane.mesh=_shared_piston_lane_mesh
		var length:=_piston_length();var end:=_attack_origin+_attack_direction*length;end.y=_ground_y(end)
		_show_ground_area(_lane,radius,length,tone,alpha)
		_set_ring(end,radius,tone,alpha)
		_show_line(_attack_origin+Vector3.UP*.45,end+Vector3.UP*.45)
	elif attack_style == "charge":
		if _lane.mesh!=_shared_lane_mesh:_lane.mesh=_shared_lane_mesh
		var dash_length := float(_attack.get("speed",9.0))*float(_attack.get("active",0.55))
		var dash_end := _attack_origin + _attack_direction*dash_length
		dash_end.y = _ground_y(dash_end)
		var hit_radius := radius+0.20 # exactly _try_charge_hit
		_set_ring(dash_end,hit_radius,tone,alpha)
		_show_ground_area(_lane,hit_radius,dash_length,tone,alpha)
		_show_line(_attack_origin+Vector3.UP*0.1,dash_end+Vector3.UP*0.1)
	else:
		_ring.hide()
		_show_ground_area(_cone,float(_attack["reach"]),float(_attack["reach"]),tone,alpha)
		_guide.hide()
	_light_mat.albedo_color = Color(tone.r,tone.g,tone.b,1.0)
	_light.scale = Vector3.ONE * (0.8+progress*0.8)

func _show_ground_area(marker: MeshInstance3D,width: float,length: float,color: Color,alpha: float) -> void:
	marker.global_position = _attack_origin
	marker.global_rotation = Vector3(0,atan2(-_attack_direction.x,-_attack_direction.z),0)
	marker.scale = Vector3(width,1.0,length)
	_area_mat.albedo_color = Color(color.r,color.g,color.b,alpha)
	_area_mat.emission = color
	marker.show()

func _set_ring(center: Vector3, radius: float, color: Color, alpha: float) -> void:
	_ring.global_position = center
	_ring.scale = Vector3(radius,0.12,radius)
	_ring_mat.albedo_color = Color(color.r,color.g,color.b,alpha)
	_ring_mat.emission = color
	_ring.show()

func _show_line(a: Vector3,b: Vector3) -> void:
	var segment := b-a
	var length := segment.length()
	if length < 0.03:
		_guide.hide()
		return
	var alignment := Basis(Quaternion(Vector3.UP,segment.normalized()))
	_guide.global_transform = Transform3D(alignment*Basis.from_scale(Vector3(1.0,length,1.0)),a+segment*0.5)
	_guide.show()

func _show_impact(center: Vector3,radius: float, duration: float) -> void:
	_impact_center = center
	_impact_center.y = _ground_y(center)
	_impact_radius = radius
	_impact_time = duration
	_impact.show()

func _update_impact(delta: float) -> void:
	if _impact_time <= 0.0:
		_impact.hide()
		return
	_impact_time = maxf(0.0,_impact_time-delta)
	var fade := clampf(_impact_time/0.32,0.0,1.0)
	_impact.global_position = _impact_center
	var radius := _impact_radius * lerpf(1.14,0.86,fade)
	_impact.scale = Vector3(radius,0.16,radius)
	var tone: Color = _profile["telegraph"]
	_impact_mat.albedo_color = Color(tone.r,tone.g,tone.b,fade*0.95)

func _update_hurt_feedback(delta: float) -> void:
	if _hurt_time <= 0.0:
		_hurt.hide()
		return
	_hurt_time = maxf(0.0,_hurt_time-delta)
	var strength := clampf(_hurt_time/0.20,0.0,1.0)
	_hurt.global_position = global_position+Vector3.UP*float(_profile["height"])*0.56
	var radius := float(_profile["radius"])*lerpf(1.8,1.0,strength)
	_hurt.scale = Vector3(radius,0.16,radius)
	_hurt_mat.albedo_color = Color(1.0,0.94,0.78,strength)
	_hurt.visible = strength>0.0

func _update_chrono() -> void:
	_chrono.visible = slow_remaining>0.0
	if not _chrono.visible:
		return
	var radius := float(_profile["radius"]) + 0.22
	_chrono.global_position = global_position+Vector3.UP*0.095
	_chrono.scale = Vector3(radius,0.12,radius)
	_chrono_mat.albedo_color = Color(0.47,0.84,1.0,0.54+0.12*sin(_elapsed*5.0))

# Presentation follows actual movement, not requested motion that may be
# blocked by collision. The body/guard yaw and attack direction stay unchanged.
func _update_locomotion_presentation(dt:float,local_rate:float)->void:
	if state!=State.SEEK:
		_loc_motion=Vector3.ZERO;_loc_idle_time=0.0;_loc_walking=false;_loc_contact_run=false
		if is_instance_valid(_model):_model.rotation.y=0.0
		return
	var measured:=_horizontal(get_real_velocity())
	_loc_motion=_loc_motion.lerp(measured,1.0-exp(-dt*12.0))
	var ground_speed:=_loc_motion.length()
	if ground_speed>.28:
		_loc_walking=true;_loc_idle_time=0.0
	elif ground_speed<.15:
		_loc_idle_time+=dt
		if _loc_idle_time>=.12:_loc_walking=false
	else:_loc_idle_time=0.0
	if is_instance_valid(_model):
		var yaw_offset:=0.0
		if not _cached_visibility and not _corner_path.is_empty() and ground_speed>.28:
			var move_yaw:=atan2(-_loc_motion.x,-_loc_motion.z)
			yaw_offset=wrapf(move_yaw-rotation.y,-PI,PI)
		_model.rotation.y=lerp_angle(_model.rotation.y,yaw_offset,1.0-exp(-dt*10.0))
	# The Erased's authored fast gait has a measured 1.652m/s planted
	# contact speed at 1x. Use it only for forward-aligned pursuit, not strafe.
	if CONTACT_GAIT_SPEED.has(kind) and _loc_walking and is_instance_valid(_model):
		var alignment:=_horizontal(-_model.global_transform.basis.z).normalized().dot(_loc_motion.normalized())
		var local_speed:=ground_speed/maxf(local_rate,.05)
		var enters:=1.6 if kind=="erased" else 1.15
		var leaves:=1.2 if kind=="erased" else .85
		if _loc_contact_run:_loc_contact_run=alignment>.65 and local_speed>leaves
		else:_loc_contact_run=alignment>.82 and local_speed>enters
	else:_loc_contact_run=false
	if _loc_walking:
		var local_speed:=ground_speed/maxf(local_rate,.05)
		if _loc_contact_run and _play_animation("StrideRun",clampf(local_speed/float(CONTACT_GAIT_SPEED.get(kind,3.2)),.18,2.6)):return
		_play_animation("Walk",clampf(local_speed/3.2,.18,1.6))
	else:_play_animation("Idle")

# Grounded positional Foley only. The new authored StrideRun has explicit
# foot-contact phases at 0/.5; legacy clips use physical distance travelled.
# The shared scene mixer handles voice priority and budget.
func _update_enemy_footfall(dt:float)->void:
	_enemy_step_cooldown=maxf(0.0,_enemy_step_cooldown-dt)
	if kind in ["patrol","witness","tidewarden"] or state!=State.SEEK or not is_on_floor() or not _loc_walking or _loc_motion.length()<.35 or global_position.distance_squared_to(player.global_position)>225.0:
		_enemy_step_phase=-1.0;_enemy_step_travel=0.0
		return
	var contact_run:=_loc_contact_run and is_instance_valid(_animation) and String(_animation_clip).to_lower().contains("striderun")
	var emit_step:=false
	if contact_run:
		var normalized:=fposmod(_animation.current_animation_position/maxf(_animation.current_animation_length,.01),1.0)
		if _enemy_step_phase>=0.0:
			var avance:=fposmod(normalized-_enemy_step_phase,1.0)
			if avance>0.0 and avance<.35:
				emit_step=(normalized<_enemy_step_phase or (_enemy_step_phase<.5 and normalized>=.5))
		_enemy_step_phase=normalized
		_enemy_step_travel=0.0
	else:
		_enemy_step_phase=-1.0
		var stride:=clampf(float(_profile["height"])*.32,.42,1.10)
		_enemy_step_travel+=minf(_horizontal(get_position_delta()).length(),.23)
		if _enemy_step_travel>=stride:
			_enemy_step_travel=fmod(_enemy_step_travel,stride);emit_step=true
	if not emit_step or _enemy_step_cooldown>0.0:return
	_enemy_step_cooldown=.13
	var family:="heavy" if kind in ["rust","captain","beast","gyrekeeper","orisonwarden"] else ("spectral" if kind in ["silence","cartographer","palimpsest"] else "light")
	var variant:=(decision_seed+_enemy_step_count)%3
	_enemy_step_count+=1
	footfall.emit(family,variant,global_position+Vector3.UP*.12,not _cached_visibility)

func _update_visual(delta: float) -> void:
	if not is_instance_valid(_model):
		return
	# Actors use imported animation if available; motion here gives readability even
	# on rigid modular models, while leaving the physics body upright.
	var run := clampf(_horizontal(get_real_velocity()).length()/4.0,0.0,1.0)
	var wave := 0.035*sin(_elapsed*8.0)*run
	if kind == "patrol":
		wave += 0.095*sin(_elapsed*3.6)+0.08
	var squeeze := 1.0
	var lean := 0.0
	if state == State.WINDUP:
		squeeze = 0.95
		lean = -0.10 if attack_style == "charge" else -0.035
	elif state == State.ACTIVE and attack_style == "charge":
		lean = 0.14
	elif state == State.STAGGER:
		lean = 0.10*sin(_elapsed*16.0)
	if _hurt_time>0.0:
		lean += 0.07 * _hurt_time/0.20
	_model.position.y = lerpf(_model.position.y,_visual_base_height+wave,clampf(delta*10.0,0.0,1.0))
	_model.rotation.x = lerpf(_model.rotation.x,lean,clampf(delta*10.0,0.0,1.0))
	_model.scale.y = lerpf(_model.scale.y,squeeze,clampf(delta*8.0,0.0,1.0))

func reveal_echo(seconds:float)->void:
	if state==State.DEAD:return
	echo_exposed_left=maxf(echo_exposed_left,clampf(seconds,0.0,6.0))
	if not is_instance_valid(_echo_mark):
		var torus:=TorusMesh.new();torus.inner_radius=.91;torus.outer_radius=1.0;torus.rings=18;torus.ring_segments=5
		_echo_mark=MeshInstance3D.new();_echo_mark.mesh=torus
		var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color("#c5abff")
		_echo_mark.material_override=mat;_echo_mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_echo_mark);_echo_mark.position.y=.10
		_echo_mark.scale=Vector3.ONE*float(_profile.radius)*1.6
	_echo_mark.show()

func take_damage(amount: float, impulse: Vector3 = Vector3.ZERO) -> void:
	if state == State.DEAD or not _initialized or not is_finite(amount) or amount <= 0.0:
		return
	_update_guard(0.0)
	var scale_factor := _guard_scale(impulse)
	var actual: float = amount * scale_factor * (1.15 if echo_exposed_left>0 and not guarded else 1.0)
	last_damage_applied = minf(health,actual)
	health = maxf(0.0,health-last_damage_applied)
	_hurt_time = 0.20
	if scale_factor<1.0:
		_guard_flash_time = 0.22
		_update_guard(0.0)
	if health <= 0.0:
		_die()
		return
	_observe_zero_hit(impulse)
	if not is_boss and impulse.is_finite() and _horizontal(impulse).length()>.10 and memory_remaining<=0.0:
		remembered_target=global_position-_horizontal(impulse).normalized()*4.0
		memory_remaining=3.0;perception_source="impact"
	if impulse.is_finite():
		var limit := 3.0 if is_boss else 6.0
		_knockback = (_knockback + _horizontal(impulse)*scale_factor).limit_length(limit)
	# Heavy single attacks can interrupt normal foes; boss stagger is explicit.
	if not is_boss and amount >= max_health*0.28:
		stagger(0.28)

## Local slow-time ability. Reapplications extend/retain the strongest slow,
## never multiply rates or change player, world or physics-clock behavior.
func apply_slow(seconds: float, factor: float = 0.45) -> void:
	if state == State.DEAD or not _initialized or not is_finite(seconds) or not is_finite(factor) or seconds <= 0.0 or factor >= 1.0:
		return
	slow_remaining = maxf(slow_remaining,clampf(seconds,0.1,8.0))
	slow_factor = minf(slow_factor,clampf(factor,0.25,0.95))
	if is_instance_valid(_animation) and not _animation_locked:
		_animation.speed_scale = _animation_rate * slow_factor
	_update_chrono()

## Local physical recoil from a fully accepted fictional plasma impact.
## Guarded targets and bosses retain their existing rules; no damage added.
func plasma_recoil(direction:Vector3)->bool:
	if is_boss or guarded or state in [State.DEAD,State.PHASE_SHIFT,State.SPAWNING] or not _initialized or health<=0.0 or not direction.is_finite():return false
	var d:=_horizontal(direction)
	if d.length_squared()<.01:return false
	_knockback=(_knockback+d.normalized()*1.4).limit_length(6.0)
	stagger(.48)
	return true

func stagger(seconds: float) -> void:
	if state == State.DEAD or state == State.SPAWNING or not _initialized or not is_finite(seconds) or seconds <= 0.0:
		return
	if state == State.PHASE_SHIFT:
		return
	var duration := clampf(seconds,0.1,0.95 if is_boss else 2.5)
	var previous_remaining := _remaining if state == State.STAGGER else 0.0
	_cancel_prediction()
	_release_attack_slot()
	state = State.STAGGER
	_remaining = maxf(previous_remaining,duration)
	_cooldown = maxf(_cooldown,_remaining+0.45)
	_attack.clear()
	attack_style = ""
	_hit_committed = true
	_clear_telegraph()
	_update_guard(0.0)

func _die() -> void:
	if _death_signaled:
		return
	_death_signaled = true
	_release_attack_slot()
	state = State.DEAD
	if is_instance_valid(_echo_mark):_echo_mark.hide()
	_cancel_prediction()
	_update_guard(0.0)
	health = 0.0
	velocity = Vector3.ZERO
	_clear_telegraph()
	if is_instance_valid(_impact):
		_impact.hide()
	if is_instance_valid(_hurt):
		_hurt.hide()
	if is_instance_valid(_chrono):
		_chrono.hide()
	if is_in_group("enemy"):
		remove_from_group("enemy")
	_collider.set_deferred("disabled",true)
	set_deferred("collision_layer",0)
	set_deferred("collision_mask",0)
	set_physics_process(false)
	# Caller receives exact location and reward before the visual disappears.
	defeated.emit(self,int(_profile["scrap"]))
	if not is_inside_tree() or is_queued_for_deletion():
		return
	slow_remaining = 0.0
	slow_factor = 1.0
	if _play_animation("Death"):
		var duration := _animation.get_animation(_animation_clip).length
		var authored := create_tween()
		# Keep authored slump visible briefly. The actor already left collision
		# and the enemy group, and the caller already received the reward.
		authored.tween_interval(clampf(duration+0.08,0.4,2.0))
		authored.tween_callback(queue_free)
	else:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(_model,"rotation:z",0.92,0.30).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(_model,"scale",Vector3.ONE*0.12,0.42).set_trans(Tween.TRANS_QUAD)
		tween.chain().tween_callback(queue_free)
