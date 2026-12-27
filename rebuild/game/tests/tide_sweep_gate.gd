extends SceneTree
const Main=preload("res://main.tscn")
const Enemy=preload("res://gameplay/enemy.gd")
var game
var boss:ScrapEnemy
var checks:=0
var fails:=0
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func _initialize()->void:call_deferred("run")
func setup()->void:
 game.campaign.restore({"version":1,"chapter":13,"ending":"awaken","afterlight_decision":"transmit","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game._start_chapter();await ticks(6);game._action("chapter_begin");await ticks(6)
 boss=game.active_boss
 boss.set_physics_process(false)
 game.player.global_position=Vector3(0,.16,-26);game.player.velocity=Vector3.ZERO
 boss.global_position=Vector3(0,.16,-36);boss.velocity=Vector3.ZERO
 await ticks(4)
func start_sweep(direction:Vector3)->void:
 boss._enter_seek();boss._cooldown=0
 var attack:Dictionary=boss._select_attack(10.0)
 check(attack.style=="sweep","Tide Warden distinct phase-one signature")
 boss._begin_attack(attack,direction)
 boss.set_physics_process(true)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func wait_active()->bool:
 for i in range(150):
  if boss.state==Enemy.State.ACTIVE:return true
  await physics_frame
 return false
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(5)
 await setup()
 var health:float=game.player.health
 start_sweep(Vector3.BACK)
 check(boss._cone.visible and not boss._sweep_core.visible,"amber warning before damaging beam")
 var origin:Vector3=boss._attack_origin;var direction:Vector3=boss._attack_direction
 await ticks(40);check(game.player.health==health and boss.state==Enemy.State.WINDUP,"no damage during first 0.67s warning")
 game._action("pause");var remaining:float=boss._remaining;await ticks(60)
 check(is_equal_approx(boss._remaining,remaining) and game.player.health==health,"pause freezes warning and damage")
 game._action("resume");check(await wait_active(),"committed active sweep follows warning")
 check(boss._guide.visible and boss._sweep_core.visible,"actual dual-layer moving beam")
 var initial_angle:float=boss._sweep_prev_angle
 await ticks(25);check(absf(boss._sweep_prev_angle-initial_angle)>.3 and boss._attack_origin==origin and boss._attack_direction==direction,"locked origin with actual angular motion")
 await ticks(50);check(game.player.health<health and boss._hit_committed,"stationary player hit by committed sweep")
 var lost:float=health-game.player.health
 check(is_equal_approx(lost,22.0),"exact one signature damage, not repeated frame damage")
 check(not boss._guide.visible and not boss._sweep_core.visible,"both beam layers removed at recovery")
 await setup();health=game.player.health
 start_sweep(Vector3.BACK);await ticks(25)
 # Isolated negative-control relocation outside the locked cone; this is not
 # a natural playthrough. Full controller routes cover moving gameplay.
 game.player.global_position=Vector3(8,.16,-43);game.player.velocity=Vector3.ZERO;await ticks(140)
 check(game.player.health==health,"outside locked angular sector receives no damage")
 await setup()
 # Actual Forge ability constructs the intended physical cover.
 var cover:Node3D=game.forge_markers.cover_a
 game.player.global_position=cover.global_position+Vector3(0,.1,1.65);game.player.velocity=Vector3.ZERO;await ticks(4)
 aim(cover.global_position+Vector3.UP*1.26);await ticks(3);game._action("forge");await ticks(85)
 check(game.world.forge_system.is_ready("cover_a"),"production Forge creates physical cover")
 boss.global_position=Vector3(-7,.16,-38);boss.velocity=Vector3.ZERO
 game.player.global_position=Vector3(-7,.16,-28);game.player.velocity=Vector3.ZERO;await ticks(4)
 health=game.player.health
 start_sweep(Vector3.BACK);check(await wait_active(),"forced isolated committed sweep behind physical cover")
 var shortest:=INF
 for i in range(63):
  if boss.state==Enemy.State.ACTIVE and boss._guide.visible:shortest=minf(shortest,boss._guide.global_transform.basis.y.length())
  await physics_frame
 check(game.player.health==health,"forged physical cover blocks actual sweep damage")
 check(shortest<6.0 and shortest>2.0,"rendered beam terminates on cover, not through it")
 await setup();start_sweep(Vector3.BACK);check(await wait_active(),"second live sweep")
 boss.stagger(.6);await ticks(2)
 check(not boss._guide.visible and not boss._sweep_core.visible,"stagger cancels both visible layers")
 print("TIDE_SWEEP_GATE ",checks-fails,"/",checks," damage=",lost," blocked_beam_length=",shortest)
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
