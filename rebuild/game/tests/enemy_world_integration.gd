## Native world + authored enemy + production player physics smoke.
## This fixture is not a full campaign or human playthrough.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/enemy_world_integration.gd
extends SceneTree

const World = preload("res://world/world.gd")
const Enemy = preload("res://gameplay/enemy.gd")
const Player = preload("res://gameplay/player.gd")
var checks: int = 0
var failures: Array[String] = []

func _initialize() -> void:
	Engine.physics_ticks_per_second = 60
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("ENEMY_WORLD PASS ",label)
	else:
		print("ENEMY_WORLD FAIL ",label)
		failures.append(label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame

func clear_of_architecture(actor: ScrapEnemy) -> bool:
	var collider: CollisionShape3D = actor.get_node("WorldCapsule")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.collision_mask = 1
	query.collide_with_areas = false
	query.margin = 0.0
	query.transform = collider.global_transform
	query.transform.origin.y += 0.09
	return actor.get_world_3d().direct_space_state.intersect_shape(query,8).is_empty()

func _run() -> void:
	var bosses := ["rust","rust","silence","zero","captain"]
	for sector in 5:
		var fixture := Node3D.new()
		fixture.name = "EnemyWorldQA_%d" % sector
		root.add_child(fixture)
		var world: Node3D = World.new()
		fixture.add_child(world)
		var data: Dictionary = world.build_sector(sector)
		var p: CharacterBody3D = Player.new()
		p.position = data["spawn"]
		fixture.add_child(p)
		p.active = true
		var actors: Array[ScrapEnemy] = []
		var positions: Array = data["enemy_positions"]
		# Boss in the most remote authored enemy anchor; normal mechanics along the path.
		var kinds: Array[String] = ["patrol","erased","beast","patrol","erased",bosses[sector]]
		check(positions.size()>=kinds.size(),String(data["sector_name"])+" provides six enemy anchors")
		for i in mini(positions.size(),kinds.size()):
			var enemy: ScrapEnemy = Enemy.new()
			enemy.configure(kinds[i],p,1.0)
			enemy.position = positions[i]
			fixture.add_child(enemy)
			actors.append(enemy)
		await ticks(44)
		var sector_name: String = data["sector_name"]
		for actor: ScrapEnemy in actors:
			check(actor.visual_source.ends_with(".glb"),sector_name+" loaded authored "+actor.kind)
			check(actor.global_position.is_finite() and absf(actor.global_position.y)<0.32,sector_name+" grounded "+actor.kind)
			check(clear_of_architecture(actor),sector_name+" capsule clear of architecture "+actor.kind)
		check(p.health==p.max_health,sector_name+" safe spawn while actors settle")
		# Production movement motor via its analog input, initial spawn only.
		var start_pos: Vector3 = p.global_position
		p.touch_move = Vector2(0,-1)
		await ticks(114)
		p.touch_move = Vector2.ZERO
		await ticks(22)
		var travelled := p.global_position.distance_to(start_pos)
		check(travelled>6.0,sector_name+" actual movement from spawn reaches encounter")
		var initial_health: float = p.health
		var encounter := false
		var first_lock_tick := -1
		var closest := INF
		for i in 240:
			await physics_frame
			for actor: ScrapEnemy in actors:
				closest = minf(closest,actor.global_position.distance_to(p.global_position))
				if actor.state in [Enemy.State.WINDUP,Enemy.State.ACTIVE]:
					encounter = true
					if first_lock_tick<0:
						first_lock_tick = i
		await process_frame
		check(encounter,sector_name+" normal traversal activates real enemy tell")
		check(p.health<initial_health and p.health>=0.0,sector_name+" actual player receives bounded attack damage")
		# Input/menu deactivation prevents stale lock, even if interrupted mid-windup.
		p.active=false
		var stopped_health: float = p.health
		await ticks(60)
		var pending_attack := false
		for actor: ScrapEnemy in actors:
			pending_attack = pending_attack or actor.state in [Enemy.State.WINDUP,Enemy.State.ACTIVE]
		check(p.health==stopped_health and not pending_attack,sector_name+" inactive player cancels all attacks")
		print("ENEMY_WORLD_METRICS sector=",sector_name," travel_m=",travelled," nearest_m=",closest," first_lock_tick=",first_lock_tick," hp_before=",initial_health," hp_after=",p.health)
		fixture.queue_free()
		await ticks(5)
		check(get_nodes_in_group("enemy").is_empty() and get_nodes_in_group("enemy_attackers").is_empty(),sector_name+" removes enemy group/attack slots on unload")
	print("ENEMY_WORLD_SUMMARY checks=",checks," passed=",checks-failures.size()," failed=",failures.size())
	if not failures.is_empty():
		print("ENEMY_WORLD_FAILURES ",JSON.stringify(failures))
	quit(0 if failures.is_empty() else 1)
