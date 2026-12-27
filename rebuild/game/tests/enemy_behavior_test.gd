## Actual Godot physics/input-independent enemy state-machine regression suite.
## Run: godot --headless --path . --script res://tests/enemy_behavior_test.gd --fixed-fps 60
extends SceneTree

const Enemy = preload("res://gameplay/enemy.gd")
const Catalog = preload("res://gameplay/enemy_catalog.gd")
var _checks: int = 0
var _fails: Array[String] = []
var _world: Node3D
var _player: MockPlayer
var _actors: Array[Node3D] = []

class MockPlayer extends CharacterBody3D:
	var hits: int = 0
	var damage: float = 0.0
	var sources: Array[Vector3] = []
	func _ready() -> void:
		collision_layer = 2
		collision_mask = 1|4
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.36
		capsule.height = 1.80
		shape.shape = capsule
		shape.position.y = 0.90
		add_child(shape)
	func take_damage(amount: float, source: Vector3) -> void:
		hits += 1
		damage += amount
		sources.append(source)
	func reset_damage() -> void:
		hits = 0
		damage = 0.0
		sources.clear()

func _initialize() -> void:
	Engine.physics_ticks_per_second = 60
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	_checks += 1
	if ok:
		print("ENEMY_CHECK PASS ",label)
	else:
		print("ENEMY_CHECK FAIL ",label)
		_fails.append(label)

func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
	# Process-phase barrier ensures final body changes are observed.
	await process_frame

func _wait_state(enemy: ScrapEnemy, wanted: int, timeout_ticks: int) -> bool:
	for i in timeout_ticks:
		await physics_frame
		if not is_instance_valid(enemy):
			return false
		if enemy.state == wanted:
			await process_frame
			return true
	return false

func _static_box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 2|4
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	_world.add_child(body)
	_actors.append(body)
	return body

func _enemy(kind: String, at: Vector3, after_add: bool = false, difficulty: float = 1.0) -> ScrapEnemy:
	var actor: ScrapEnemy = Enemy.new()
	actor.position = at
	if after_add:
		_world.add_child(actor)
		actor.configure(kind,_player,difficulty)
	else:
		actor.configure(kind,_player,difficulty)
		_world.add_child(actor)
	_actors.append(actor)
	return actor

func _reset(player_at: Vector3 = Vector3.ZERO) -> void:
	for actor: Node3D in _actors:
		if is_instance_valid(actor):
			actor.queue_free()
	_actors.clear()
	await _ticks(3)
	_player.position = player_at + Vector3.UP*0.015
	_player.reset_damage()
	_static_box(Vector3(0,-0.5,0),Vector3(90,1,90))
	await _ticks(4)

func _run() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	_player = MockPlayer.new()
	_world.add_child(_player)

	var kinds := ["patrol","erased","beast","rust","silence","zero","captain"]
	var unique_names := {}
	for kind: String in kinds:
		var profile := Catalog.get_profile(kind)
		unique_names[profile["name"]] = true
		_check(float(profile["health"]) > 0 and float(profile["radius"])>0 and float(profile["height"])>=float(profile["radius"])*2.0,"valid physical profile "+kind)
		for attack: Dictionary in profile["attacks"]:
			_check(float(attack["windup"]) >= 0.6 and float(attack["recover"]) >= 0.6,"fair tell and recovery "+kind+"/"+String(attack["style"]))
	_check(unique_names.size()==7,"seven distinct actor identities")
	var fresh := Catalog.get_profile("patrol")
	fresh["health"] = -20
	_check(Catalog.get_profile("patrol")["health"]>0,"profile copies are isolated")
	await _reset(Vector3.ZERO)

	var require_assets := "--require-assets" in OS.get_cmdline_user_args()
	for actor_kind: String in kinds:
		var expected_path := "res://assets/characters/%s.glb" % actor_kind
		if ResourceLoader.exists(expected_path,"PackedScene") or require_assets:
			var probe := _enemy(actor_kind,Vector3(0,0.015,35.0))
			_check(probe.visual_source==expected_path,"actual original actor GLB loaded "+actor_kind)
			var clips_valid := true
			for named_clip: String in ["Idle","Walk","Attack","Stagger","Death"]:
				clips_valid = clips_valid and probe._find_clip(named_clip) != &""
			_check(clips_valid,"five authored animation clips "+actor_kind)
			probe.queue_free()
		else:
			print("ENEMY_FIXTURE asset not imported; fallback QA only ",actor_kind)
	await _reset(Vector3.ZERO)

	var patrol := _enemy("patrol",Vector3(0,0.015,5.5))
	_check(patrol.collision_layer == 4 and patrol.collision_mask==7 and patrol.is_in_group("enemy"),"collision layers and enemy group")
	_check(patrol.state == Enemy.State.SPAWNING and patrol.health == patrol.max_health,"configured before add")
	_check(patrol.visual_source != "","visual instantiated, source="+patrol.visual_source)
	await _ticks(42)
	_check(_player.hits==0 and patrol.state==Enemy.State.SPAWNING,"spawn grace prevents surprise hit")
	_check(await _wait_state(patrol,Enemy.State.WINDUP,160),"patrol winds up an attack")
	_check(patrol.attack_style=="pulse" and patrol.get_node("IncomingArea").visible and patrol.get_node("AttackDirection").visible,"visible locked pulse marker")
	_check(_player.hits==0,"windup is not damage")
	_player.position = Vector3(4.2,0.015,0.0)
	_check(await _wait_state(patrol,Enemy.State.RECOVER,120),"patrol commits then recovers after dodge")
	_check(_player.hits==0,"lateral dodge escapes the locked pulse")
	_check(await _wait_state(patrol,Enemy.State.WINDUP,300),"patrol attacks again after cooldown")
	_check(await _wait_state(patrol,Enemy.State.ACTIVE,110),"stationary target receives committed pulse")
	if is_instance_valid(patrol._animation):
		var attack_animation := patrol._animation.get_animation(patrol._find_clip("Attack"))
		var animation_fraction := patrol._animation.current_animation_position/attack_animation.length
		_check(animation_fraction>=0.48 and animation_fraction<=0.59,"imported attack peak synchronized with damage commit")
	await _ticks(4)
	_check(_player.hits==1 and _player.damage>0 and _player.damage<15,"single bounded patrol hit")
	_check(_player.sources.size()==1 and _player.sources[0].is_finite(),"source position delivered")
	await _ticks(36)
	_check(_player.hits==1,"recovery never repeats attack")

	# Static cover placed during a lock: tests geometry at impact, not just on selection.
	await _reset(Vector3.ZERO)
	patrol = _enemy("patrol",Vector3(0,0.015,5.0),true)
	_check(patrol.is_in_group("enemy") and patrol.state==Enemy.State.SPAWNING,"configured after add")
	_check(await _wait_state(patrol,Enemy.State.WINDUP,230),"cover fixture first obtains lock")
	_static_box(Vector3(0,1.5,2.5),Vector3(9,3,0.55))
	await _ticks(12)
	_check(await _wait_state(patrol,Enemy.State.RECOVER,125),"blocked pulse still resolves normally")
	_check(_player.hits==0,"new static cover blocks committed pulse")
	await _ticks(110)
	_check(_player.hits==0,"enemy cannot damage through cover")
	_check(patrol.global_position.z>2.5,"capsule does not cross wall")

	await _reset(Vector3.ZERO)
	var erased := _enemy("erased",Vector3(0,0.015,2.05))
	_check(await _wait_state(erased,Enemy.State.WINDUP,220),"erased melee windup")
	_check(erased.attack_style=="melee","erased uses distinct melee")
	var cone: MeshInstance3D = erased.get_node("IncomingCone")
	_check(cone.visible and not erased.get_node("IncomingArea").visible and is_equal_approx(cone.scale.z,2.35),"melee shows true directional hazard cone, not inaccurate circle")
	_check((-cone.global_transform.basis.z.normalized()).dot(erased._attack_direction)>0.99,"melee hazard direction equals committed direction")
	var original_pos := erased.global_position
	_player.position = original_pos + Vector3(0,0,1.55)
	_check(await _wait_state(erased,Enemy.State.RECOVER,120),"erased melee recovery")
	_check(_player.hits==0,"behind committed swing is outside melee arc")
	await _reset(Vector3.ZERO)
	erased = _enemy("erased",Vector3(0,0.015,2.05))
	_check(await _wait_state(erased,Enemy.State.WINDUP,220),"melee lock for static contact")
	_check(await _wait_state(erased,Enemy.State.ACTIVE,120),"melee active")
	_check(_player.hits==1 and _player.damage>0,"melee hits target only on committed arc")

	await _reset(Vector3.ZERO)
	var hound := _enemy("beast",Vector3(0,0.015,5.9))
	_check(await _wait_state(hound,Enemy.State.WINDUP,210),"hound charges with anticipation")
	_check(hound.attack_style=="charge","hound charge not generic melee")
	var lane: MeshInstance3D = hound.get_node("ChargeLane")
	_check(lane.visible and is_equal_approx(lane.scale.x,1.52) and is_equal_approx(lane.scale.z,10.2*0.52),"dash hazard lane matches swept hit radius and maximum travel")
	_check(await _wait_state(hound,Enemy.State.ACTIVE,120),"charge active")
	var pre_dash: Vector3 = hound.global_position
	await _ticks(45)
	_check(hound.global_position.distance_to(pre_dash)>1.5,"actual dash moves physics body")
	_check(_player.hits<=1,"dash damage can commit at most once")
	_check(hound.global_position.is_finite(),"dash motion finite")

	await _reset(Vector3.ZERO)
	hound = _enemy("beast",Vector3(0,0.015,5.9))
	_check(await _wait_state(hound,Enemy.State.WINDUP,210),"charge dodge fixture lock")
	_player.position = Vector3(4.5,0.015,0.0)
	_check(await _wait_state(hound,Enemy.State.RECOVER,160),"charge finishes recovery after dodge")
	_check(_player.hits==0,"charge direction does not home after windup")

	await _reset(Vector3.ZERO)
	var rust := _enemy("rust",Vector3(0,0.015,3.6))
	_check(await _wait_state(rust,Enemy.State.WINDUP,230),"rust boss first phase")
	_check(rust.is_boss and rust.attack_style=="shock","rust radial signature move")
	var old_health: float = rust.health
	rust.take_damage(old_health*0.47,Vector3(20,12,0))
	_check(rust.health<old_health and rust.health>0,"boss takes bounded actual damage")
	await _ticks(2)
	_check(rust.state==Enemy.State.PHASE_SHIFT and rust.phase==2,"boss phase-two break with tell")
	_check(_player.hits==0,"phase shift does no free damage")
	_check(rust.get_node("IncomingArea").visible,"phase shift ring feedback")
	await _ticks(54)
	_check(rust.state!=Enemy.State.PHASE_SHIFT,"phase shift ends")
	rust.take_damage(rust.max_health*0.34)
	await _ticks(2)
	_check(rust.phase==3 and rust.state==Enemy.State.PHASE_SHIFT,"third phase reachable")
	var reward: Array[int] = []
	rust.defeated.connect(func(_actor: Node3D, value: int): reward.append(value))
	rust.take_damage(-100)
	rust.take_damage(INF)
	_check(reward.is_empty() and rust.health>0,"negative or nonfinite damage rejected")
	rust.take_damage(1000)
	rust.take_damage(1000)
	_check(rust.health==0 and rust.state==Enemy.State.DEAD,"health clamps to zero")
	_check(reward.size()==1 and reward[0]==52,"defeat reward exactly once")
	_check(not rust.is_in_group("enemy"),"dead actor removed before reward processing")
	await _ticks(126)
	_check(not is_instance_valid(rust),"death visual cleans actor")

	await _reset(Vector3.ZERO)
	patrol = _enemy("patrol",Vector3(0,0.015,5.4))
	_check(await _wait_state(patrol,Enemy.State.WINDUP,230),"stagger fixture first obtains lock")
	patrol.stagger(1.2)
	_check(patrol.state==Enemy.State.STAGGER and not patrol.get_node("IncomingArea").visible,"stagger interrupts windup and hides marker")
	await _ticks(68)
	_check(_player.hits==0 and patrol.state==Enemy.State.STAGGER,"stagger prevents stale hit")
	await _ticks(12)
	_check(patrol.state!=Enemy.State.STAGGER,"stagger recovers on time")

	# Local time-dilation retains collision physics and stretches telegraphs.
	await _reset(Vector3.ZERO)
	patrol = _enemy("patrol",Vector3(0,0.015,5.4))
	_check(await _wait_state(patrol,Enemy.State.WINDUP,230),"slow fixture obtains visible lock")
	var before_clock: float = patrol._remaining
	var old_time_scale := Engine.time_scale
	patrol.apply_slow(1.0,0.45)
	_check(patrol.get_node("ChronometerField").visible and is_equal_approx(patrol.slow_factor,0.45),"slow has independent cyan field")
	await _ticks(30)
	var progressed: float = before_clock-patrol._remaining
	_check(patrol.state==Enemy.State.WINDUP and progressed>0.19 and progressed<0.28,"slow advances attack clock at local 45 percent")
	_check(Engine.time_scale==old_time_scale and patrol.collision_layer==4 and patrol.collision_mask==7,"slow never changes world clock or collisions")
	_check(_player.hits==0,"slow stretches the dodge window without auto-hitting")
	await _ticks(34)
	_check(patrol.slow_remaining==0.0 and patrol.slow_factor==1.0 and not patrol.get_node("ChronometerField").visible,"slow expires in real seconds")
	_check(await _wait_state(patrol,Enemy.State.ACTIVE,90),"normal attack resumes after slow")
	_check(_player.hits==1,"time dilation does not duplicate damage")

	await _reset(Vector3.ZERO)
	var normal_actor := _enemy("erased",Vector3(-1.3,0.015,12.0))
	var slow_actor := _enemy("erased",Vector3(1.3,0.015,12.0))
	await _ticks(66)
	slow_actor.apply_slow(3.0,0.45)
	var normal_start := normal_actor.position
	var slowed_start := slow_actor.position
	await _ticks(60)
	var normal_travel := normal_start.distance_to(normal_actor.position)
	var slow_travel := slowed_start.distance_to(slow_actor.position)
	_check(normal_travel>2.0 and slow_travel>0.5 and slow_travel<normal_travel*0.72,"local slow reduces measured movement; no fake freeze")
	slow_actor.apply_slow(1.0,0.85)
	_check(is_equal_approx(slow_actor.slow_factor,0.45),"slows don't compound or override stronger effect")

	# Each catalog kind actually instantiates and runs a distinct finite encounter.
	for kind: String in ["silence","zero","captain"]:
		await _reset(Vector3.ZERO)
		var distance: float = 2.6 if kind=="zero" else 6.2
		var enemy := _enemy(kind,Vector3(0,0.015,distance))
		_check(await _wait_state(enemy,Enemy.State.WINDUP,240),kind+" locks attack")
		_check(enemy.attack_style==("melee" if kind=="zero" else "pulse"),kind+" has intended signature")
		_check(await _wait_state(enemy,Enemy.State.ACTIVE,130),kind+" commits")
		_check(_player.hits==1,kind+" damage once")
		if kind=="silence":
			_check(await _wait_state(enemy,Enemy.State.RECOVER,100),"Silence exposes integrity during recovery")
		enemy.take_damage(enemy.max_health*0.50)
		await _ticks(2)
		_check(enemy.phase==2 and enemy.state==Enemy.State.PHASE_SHIFT,kind+" transitions to phase-two")

	# Silence's memory barrier is a distinct, visible, non-impervious boss mechanic.
	await _reset(Vector3.ZERO)
	var silence := _enemy("silence",Vector3(0,0.015,6.3))
	_check(silence.guarded and silence.get_node("MemoryBarrier").visible,"Silence barrier visible at spawn")
	var guard_health := silence.health
	silence.take_damage(25.0)
	_check(is_equal_approx(guard_health-silence.health,10.0) and is_equal_approx(silence.last_damage_applied,10.0),"guarded Silence takes 40 percent, never immune")
	_check(await _wait_state(silence,Enemy.State.WINDUP,230),"guarded Silence windup")
	_check(silence.guarded,"barrier persists through telegraph")
	_check(await _wait_state(silence,Enemy.State.RECOVER,160),"Silence recovery vulnerability reached")
	_check(not silence.guarded and not silence.get_node("MemoryBarrier").visible,"barrier drops during recovery")
	var open_health := silence.health
	silence.take_damage(25.0)
	_check(is_equal_approx(open_health-silence.health,25.0),"recovery hit deals full integrity loss")
	await _ticks(90)
	silence.stagger(0.9)
	_check(not silence.guarded and silence.state==Enemy.State.STAGGER,"explicit stagger also exposes barrier")
	open_health = silence.health
	silence.take_damage(10.0)
	_check(is_equal_approx(open_health-silence.health,10.0),"stagger hit full damage")
	var silence_reward: Array[int] = []
	silence.defeated.connect(func(_actor: Node3D, value: int): silence_reward.append(value))
	silence.take_damage(silence.health+1.0)
	_check(silence.state==Enemy.State.DEAD and silence_reward==[58],"Silence remains killable through vulnerability")
	await _reset(Vector3.ZERO)
	silence = _enemy("silence",Vector3(0,0.015,6.3))
	silence.take_damage(silence.health/0.4+2.0)
	_check(silence.state==Enemy.State.DEAD,"even guarded boss can take lethal damage")

	# Rust's visible bulwark absorbs only frontal damage, unlike Silence.
	await _reset(Vector3.ZERO)
	rust = _enemy("rust",Vector3(0,0.015,3.6))
	_check(rust.guarded and rust.get_node("FrontalBulwark").visible,"Rust copper shield is deployed at approach")
	var front_health := rust.health
	var frontal_impulse := rust.global_transform.basis.z.normalized()
	rust.take_damage(20.0,frontal_impulse)
	_check(is_equal_approx(front_health-rust.health,13.0),"Rust front guard transmits 65 percent")
	front_health = rust.health
	rust.take_damage(20.0,rust.global_transform.basis.x.normalized())
	_check(is_equal_approx(front_health-rust.health,20.0),"Rust flank bypasses shield")
	_check(await _wait_state(rust,Enemy.State.WINDUP,230),"Rust starts signature attack guarded")
	_check(await _wait_state(rust,Enemy.State.RECOVER,160),"Rust recovery full vulnerability")
	_check(not rust.guarded and not rust.get_node("FrontalBulwark").visible,"Rust front shield opens in recovery")
	front_health = rust.health
	rust.take_damage(15.0,rust.global_transform.basis.z.normalized())
	_check(is_equal_approx(front_health-rust.health,15.0),"Rust recovery frontal hit full damage")

	# Zero learns the attack pattern only after phase two, and the counter guard
	# is finite, visible, directional and distinct from Rust's persistent shield.
	await _reset(Vector3.ZERO)
	var zero := _enemy("zero",Vector3(0,0.015,2.75))
	await _ticks(70)
	_check(not zero.guarded,"Zero phase one has no parry")
	zero.take_damage(zero.max_health*0.48)
	await _ticks(2)
	_check(zero.phase==2,"Zero unlocks counter guard in phase two")
	_check(await _wait_state(zero,Enemy.State.WINDUP,300),"Zero starts phase-two attack")
	_check(await _wait_state(zero,Enemy.State.RECOVER,180),"Zero has full normal recovery first")
	_check(not zero.guarded,"Zero is exposed during recovery")
	var repeat_health := zero.health
	for hit in 3:
		zero.take_damage(5.0,zero.global_transform.basis.z.normalized())
	_check(is_equal_approx(repeat_health-zero.health,15.0),"three repeated frontal hits are not retroactively mitigated")
	_check(zero.guard_status=="counter_warning" and not zero.guarded and zero.get_node("CounterGuard").visible,"Zero announces prediction before defense")
	_check(await _wait_state(zero,Enemy.State.SEEK,150),"Zero transitions to post-attack seek")
	_check(zero.guard_status=="counter_warning" and not zero.guarded,"post-recovery warning remains non-defensive")
	await _ticks(25)
	_check(zero.guarded and zero.guard_status=="counter_guard" and zero.get_node("CounterGuard").visible,"Zero brief violet counter guard visibly deployed")
	front_health = zero.health
	zero.take_damage(10.0,zero.global_transform.basis.z.normalized())
	_check(is_equal_approx(front_health-zero.health,5.5),"Zero parry takes 55 percent frontal damage")
	front_health = zero.health
	zero.take_damage(10.0,zero.global_transform.basis.x.normalized())
	_check(is_equal_approx(front_health-zero.health,10.0),"Zero counter guard can be flanked")
	await _ticks(36)
	_check(not zero.guarded and not zero.get_node("CounterGuard").visible,"Zero counter guard expires without artificial immunity")

	await _reset(Vector3.ZERO)
	var cluster: Array[ScrapEnemy] = []
	for i in 20:
		var angle: float = TAU*float(i)/20.0
		var radius := 9.0+float(i%3)
		var foe := _enemy(["patrol","beast","erased"][i%3],Vector3(cos(angle)*radius,0.015,sin(angle)*radius))
		cluster.append(foe)
	await _ticks(60)
	_check(_player.hits==0,"20-actor grace has no spawn hits")
	var start_usec := Time.get_ticks_usec()
	var max_lock_count := 0
	for tick in 300:
		await physics_frame
		max_lock_count = maxi(max_lock_count,get_nodes_in_group("enemy_attackers").size())
	await process_frame
	_check(max_lock_count<=2 and max_lock_count>=1,"crowd attack arbitration limits simultaneous normal locks")
	var elapsed_ms := float(Time.get_ticks_usec()-start_usec)/1000.0
	var finite := true
	var ground := true
	var closest_pair := INF
	for first in cluster.size():
		var actor := cluster[first]
		finite = finite and actor.global_position.is_finite() and actor.velocity.is_finite()
		ground = ground and actor.global_position.y>=-0.1
		for second in range(first+1,cluster.size()):
			closest_pair = minf(closest_pair,actor.global_position.distance_to(cluster[second].global_position))
	_check(finite and ground,"20 enemies maintain finite grounded motion")
	_check(closest_pair>0.35,"capsule crowd keeps distinct centers")
	print("ENEMY_METRICS cluster=20 ticks=300 wall_ms=",elapsed_ms," closest_pair_m=",closest_pair," hits=",_player.hits," damage=",_player.damage)
	await _reset()
	_world.queue_free()
	await _ticks(4)
	print("ENEMY_SUMMARY checks=",_checks," passed=",_checks-_fails.size()," failed=",_fails.size())
	if not _fails.is_empty():
		print("ENEMY_FAILURES ",JSON.stringify(_fails))
	quit(0 if _fails.is_empty() else 1)
