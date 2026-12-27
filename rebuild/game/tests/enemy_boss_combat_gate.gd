## Production encounter gate: starts each boss chapter at a controlled *valid*
## nearby position, then uses normal camera look + analog movement + action UI
## signals to defeat it. No direct enemy damage or health assignment.
## This is a repeatable combat fixture, not a whole independent campaign.
extends SceneTree

const Main = preload("res://main.tscn")
const Enemy = preload("res://gameplay/enemy.gd")
var game
var checks: int = 0
var failures: Array[String] = []
const BOSS_CHAPTERS := [2,7,8,9]
const BOSS_NAMES := ["rust","silence","zero","captain"]

func _initialize() -> void:
	Engine.physics_ticks_per_second = 60
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks += 1
	print("BOSS_GATE ","PASS " if ok else "FAIL ",label)
	if not ok:
		failures.append(label)
func ticks(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame

func aim_at(pos: Vector3) -> void:
	var d: Vector3 = pos-game.player.global_position
	if d.length_squared()<0.01:
		return
	var desired_yaw := atan2(-d.x,-d.z)
	var angular := wrapf(desired_yaw-game.player.yaw,-PI,PI)
	game.player.look(Vector2(-angular/0.003,0))
	await ticks(2)
	var direction: Vector3 = game.player.camera.global_position.direction_to(pos)
	var desired_pitch := asin(clampf(direction.y,-1,1))
	game.player.look(Vector2(0,-(desired_pitch-game.player.pitch)/0.003))
	await ticks(2)

func valid_player_start(boss: ScrapEnemy) -> Vector3:
	var space := boss.get_world_3d().direct_space_state
	var pos := boss.global_position
	var capsule := CapsuleShape3D.new()
	capsule.radius=0.38
	capsule.height=1.75
	for offset: Vector3 in [Vector3(0,0,5.4),Vector3(-5.4,0,0),Vector3(5.4,0,0),Vector3(0,0,-5.4),Vector3(-4,0,4),Vector3(4,0,4),Vector3(-4,0,-4),Vector3(4,0,-4)]:
		var candidate := pos+offset
		candidate.y = 0.06
		if absf(candidate.x)>35.0 or absf(candidate.z)>35.0:
			continue
		var body_query := PhysicsShapeQueryParameters3D.new()
		body_query.shape = capsule
		body_query.transform = Transform3D(Basis.IDENTITY,candidate+Vector3.UP*0.875)
		body_query.collision_mask=1|4
		if not space.intersect_shape(body_query,8).is_empty():
			continue
		var ray := PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*1.6,boss.global_position+Vector3.UP*1.3,1)
		if space.intersect_ray(ray).is_empty():
			return candidate
	return Vector3.INF

func emit_action(name: String) -> void:
	# Same action signal as actual HUD control.
	game.hud.action.emit(name,null)

func _run() -> void:
	root.size = Vector2i(1280,720)
	game=Main.instantiate()
	root.add_child(game)
	await ticks(10)
	check(game.hud!=null,"production game and HUD loaded")
	for slot in BOSS_CHAPTERS.size():
		var chapter: int = BOSS_CHAPTERS[slot]
		var kind: String = BOSS_NAMES[slot]
		game.campaign.restart()
		game.campaign.chapter=chapter
		game.campaign.difficulty=1
		game.campaign.camera_mode="fpp"
		game._load_sector(int(game.campaign.mission().sector),false)
		game._set_state("play")
		game.hud.show_game()
		await ticks(8)
		var boss: ScrapEnemy = game.active_boss
		check(is_instance_valid(boss) and boss.kind==kind and boss.visual_source.ends_with(".glb"),kind+" real story boss model")
		if not is_instance_valid(boss):
			continue
		var start := valid_player_start(boss)
		check(start.is_finite(),kind+" validated open initial encounter position")
		if not start.is_finite():
			continue
		# The one setup position is explicitly a QA checkpoint. From here on, all
		# motion and damage are production interactions, including energy/cooldown.
		game.player.global_position=start
		await ticks(8)
		var start_tick := Engine.get_physics_frames()
		var wall_start := Time.get_ticks_usec()
		var resisted_hits := 0
		var max_phase := 1
		var acts := 0
		var hits := 0
		var phase_damage: Dictionary = {1:0.0,2:0.0,3:0.0}
		var start_hp := float(boss.health)
		var start_player_hp := float(game.player.health)
		var previous_player_pos: Vector3 = game.player.global_position
		var moved := 0.0
		var strafe_sign: float = -1.0
		var used_shield := 0
		var step := 0
		while step<150 and is_instance_valid(boss) and boss.state!=Enemy.State.DEAD and game.state=="play":
			step+=1
			max_phase=maxi(max_phase,boss.phase)
			var center: Vector3 = boss.get_node("WorldCapsule").global_position
			await aim_at(center)
			if not is_instance_valid(boss) or boss.state==Enemy.State.DEAD:
				break
			var distance: float=game.player.global_position.distance_to(boss.global_position)
			var move := Vector2.ZERO
			if boss.state==Enemy.State.WINDUP and boss.attack_style in ["charge","pulse"]:
				move=Vector2(strafe_sign,0.0)
			elif boss.state==Enemy.State.WINDUP and boss.attack_style in ["shock","melee"] and distance<5.4:
				move=Vector2(0,1.0)
			elif distance>11.5:
				move=Vector2(0,-1.0)
			elif distance<3.2:
				move=Vector2(strafe_sign,0.4)
			elif not bool(boss.guarded) and kind in ["rust","zero"] and boss.state==Enemy.State.RECOVER:
				move=Vector2.ZERO
			else:
				move=Vector2(strafe_sign*0.40,0)
			if step%15==0:
				strafe_sign*=-1
			game.player.touch_move=move
			if game.player.health<65.0 and float(game.cooldowns.get("shield",0.0))<=0.01 and game.player.energy>=24.0:
				emit_action("shield")
				used_shield+=1
			if float(game.cooldowns.get("arc",0.0))<=0.01 and game.player.energy>=7.0 and distance<29.0 and boss.state!=Enemy.State.PHASE_SHIFT:
				var before: float=boss.health
				var phase_before: int=boss.phase
				emit_action("attack")
				acts+=1
				var dealt := before-boss.health
				if dealt>0:
					hits+=1
					if dealt<minf(before,32.0)-0.01:
						resisted_hits+=1
					phase_damage[phase_before]=float(phase_damage[phase_before])+dealt
				if boss.state==Enemy.State.DEAD:
					break
			await ticks(12)
			var current_pos: Vector3 = game.player.global_position
			moved+=current_pos.distance_to(previous_player_pos)
			previous_player_pos=current_pos
		game.player.touch_move=Vector2.ZERO
		await ticks(8)
		var elapsed_sim := float(Engine.get_physics_frames()-start_tick)/float(Engine.physics_ticks_per_second)
		var elapsed_wall := (Time.get_ticks_usec()-wall_start)/1000000.0
		var ended: bool = game.campaign.progress==1
		check(ended and game.mission_complete,kind+" real normal attack actions defeat boss and open extraction")
		check(max_phase>=3 and float(phase_damage[1])>0 and float(phase_damage[2])>0 and float(phase_damage[3])>0,kind+" actual damage recorded in all three phases")
		check(hits>0 and acts>=hits,kind+" actual raycast hit accounting")
		check(game.player.health>0 and game.state=="play",kind+" normal player survives")
		check(moved>1.0,kind+" actual analog combat movement")
		check(float(phase_damage[1])+float(phase_damage[2])+float(phase_damage[3]) >= start_hp-0.01 if ended else false,kind+" complete health removed only by production abilities")
		print("BOSS_GATE_METRICS kind=",kind," hp_start=",start_hp," player_start=",start_player_hp," player_end=",game.player.health," attempts=",acts," hits=",hits," phase_damage=",phase_damage," max_phase=",max_phase," moved_m=",moved," shield_casts=",used_shield," steps=",step," sim_s=",elapsed_sim," wall_s=",elapsed_wall," resisted_hits=",resisted_hits)
	# Negative control: same production bosses against a stationary player. This
	# establishes that avoiding visible tells in the prior fixture was meaningful,
	# rather than the boss attack path being non-functional.
	for slot in BOSS_CHAPTERS.size():
		var chapter: int = BOSS_CHAPTERS[slot]
		var kind: String = BOSS_NAMES[slot]
		game.campaign.restart()
		game.campaign.chapter=chapter
		game.campaign.difficulty=1
		game.campaign.camera_mode="fpp"
		game._load_sector(int(game.campaign.mission().sector),false)
		game._set_state("play")
		game.hud.show_game()
		await ticks(8)
		var boss: ScrapEnemy = game.active_boss
		if not is_instance_valid(boss):
			check(false,kind+" stationary threat fixture missing boss")
			continue
		var start := valid_player_start(boss)
		if not start.is_finite():
			check(false,kind+" stationary threat valid initial position")
			continue
		game.player.global_position=start
		game.player.touch_move=Vector2.ZERO
		await ticks(35)
		check(game.player.health==100.0,kind+" negative control respects grace")
		await ticks(780)
		check(game.player.health<=83.0,kind+" ignoring attack tells causes meaningful actual damage")
		print("BOSS_PRESSURE_METRICS kind=",kind," sim_s=13.0 hp_remaining=",game.player.health," boss_state=",boss.state," player_state=",game.state)
	print("BOSS_GATE_SUMMARY checks=",checks," passed=",checks-failures.size()," failed=",failures.size())
	if not failures.is_empty():
		print("BOSS_GATE_FAILURES ",JSON.stringify(failures))
	game.queue_free()
	await ticks(10)
	# Fast fixed-fps tests finish simulated seconds in milliseconds; the real
	# audio-server mixer must be allowed to drain after scene teardown.
	OS.delay_msec(650)
	await ticks(10)
	quit(0 if failures.is_empty() else 1)
