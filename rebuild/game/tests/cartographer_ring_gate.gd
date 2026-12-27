extends SceneTree
## Direct controlled combat fixture for warning/ward/occlusion cases;
## natural campaign traversal and boss defeats use a separate route.
const Main=preload("res://main.tscn")
const Enemy=preload("res://gameplay/enemy.gd")
const Layout=preload("res://world/meridian_prism_layout.gd")
var game
var boss:ScrapEnemy
var checks:=0;var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func action(id:String,v:Variant=null)->void:game.hud.action.emit(id,v)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func setup()->void:
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game._start_chapter();await ticks(8)
 action("chapter_begin");await ticks(8)
 boss=game.active_boss
 if not is_instance_valid(boss):return
 boss.set_physics_process(false)
 game.player.global_position=Vector3(0,.15,-2);game.player.velocity=Vector3.ZERO
 boss.global_position=Vector3(0,.15,-12);boss.velocity=Vector3.ZERO
 await ticks(9)
func start_ring()->void:
 boss._enter_seek();boss._cooldown=0
 var attack:Dictionary=boss._select_attack(10.0)
 check(attack.style=="ringwave","phase-one signature is distinct")
 boss._begin_attack(attack,Vector3.BACK)
 boss.set_physics_process(true)
func wait_active()->bool:
 for i in range(160):
  if boss.state==Enemy.State.ACTIVE:return true
  await physics_frame
 return false
func blocker(at:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0
 var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(4,2.2,.6)
 c.shape=shape;b.add_child(c);game.world.add_child(b);b.global_position=at
 return b
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await ticks(6);await setup()
 check(is_instance_valid(boss) and boss.kind=="cartographer" and boss.is_boss,"actual Chapter XVI spawns original guardian")
 if not is_instance_valid(boss) or boss.kind!="cartographer":quit(2);return
 check(boss.visual_source=="res://assets/characters/mobile/cartographer.glb" and boss._animation!=null and boss._animation.get_animation_list().size()>=5,"native mobile asset and all five authored animations")
 check(boss.guarded and boss.guard_status=="meridian_ward" and boss._guard_shell.visible,"actual closed circuit shows visible ward")
 boss.take_damage(100,Vector3.FORWARD);check(is_equal_approx(boss.last_damage_applied,16),"closed ward resists exactly 84%")
 var prism=game.world.prism_system
 var ward:Node3D=prism.station("ward")
 game.player.global_position=Vector3(10,.15,-31.6);game.player.velocity=Vector3.ZERO;await ticks(7)
 var energy:float=game.player.energy
 aim(ward.global_position+Vector3.UP*8);await ticks(2);action("prism")
 check(not prism.turns.has("ward") and game.player.energy>=energy-.01,"wrong ward aim never spends")
 aim(ward.global_position);await ticks(2);action("prism");await ticks(47)
 check(prism.ward_open and boss.prism_exposed and not boss.guarded and not boss._guard_shell.visible,"actual UI cast redirects physically connected ward and exposes boss")
 boss.take_damage(100,Vector3.FORWARD);check(is_equal_approx(boss.last_damage_applied,100),"exposed damage exactly full")
 var rem:float=prism.ward_remaining
 action("pause");await ticks(90)
 check(is_equal_approx(prism.ward_remaining,rem) and boss.prism_exposed,"pause freezes ward exposure")
 action("resume");await ticks(458)
 check(not prism.ward_open and not boss.prism_exposed and boss.guarded and boss._guard_shell.visible,"actual expired ward restores defense")
 await setup();var health:float=game.player.health
 start_ring()
 check(boss._ring.visible and not boss._ringwave.visible and boss._sweep_voice.stream!=null,"visible outer warning and actual spatial cue before wave")
 await ticks(43)
 check(boss.state==Enemy.State.WINDUP and game.player.health==health,"no warning damage")
 check(await wait_active(),"windup commits expanding wave")
 var origin:Vector3=boss._attack_origin
 var r:float=boss._ringwave_radius
 check(boss._ringwave.visible and boss._sweep_voice.stream!=null and boss._sweep_voice.stream.resource_path.ends_with("meridian_ringwave.wav"),"active expanding band and distinct cue")
 await ticks(24)
 check(boss._ringwave_radius>r+2.7 and boss._attack_origin==origin and game.player.health==health,"locked origin and actual travelling radius; no premature damage")
 var prior:float=boss._ringwave_radius
 action("pause");await ticks(55)
 check(is_equal_approx(boss._ringwave_radius,prior) and game.player.health==health,"pause freezes moving hazard")
 action("resume");await ticks(90)
 var loss:float=health-game.player.health
 check(is_equal_approx(loss,23.0) and boss._hit_committed,"stationary in-path player takes exactly one hit")
 check(not boss._ringwave.visible and not boss._sweep_voice.playing,"recovery clears active band and voice")
 await setup();health=game.player.health
 var barrier:=blocker(Vector3(0,1.1,-7.5));await ticks(4)
 start_ring();check(await wait_active(),"second live wave with physical blocker")
 var clipped:float=boss._ringwave_occlusion[int(Enemy.RING_SEGMENTS/4)]
 check(clipped<5.0 and clipped>3.5,"visual radial segment clipped to actual wall")
 await ticks(118)
 check(game.player.health==health,"real wall blocks moving wave damage")
 barrier.queue_free();await ticks(3)
 await setup();health=game.player.health
 start_ring();await ticks(35)
 game.player.global_position=Vector3(0,.15,12);game.player.velocity=Vector3.ZERO;await ticks(170)
 check(game.player.health==health,"outside maximum committed radius remains safe")
 await setup();health=game.player.health
 start_ring();check(await wait_active(),"fourth live wave")
 boss.stagger(.6);await ticks(4)
 check(not boss._ringwave.visible and not boss._sweep_voice.playing and game.player.health==health,"stagger interrupts hazard before damage")
 await setup();health=game.player.health
 start_ring();check(await wait_active(),"shield control wave")
 action("shield");await ticks(118)
 check(is_equal_approx(health-game.player.health,4.6),"actual shield attenuates ringwave")
 print("CARTOGRAPHER_RING_GATE ",checks-fails,"/",checks," stationary_damage=",loss," clipped_m=",clipped," shield_damage=",health-game.player.health)
 game.queue_free();await process_frame;OS.delay_msec(500);quit(1 if fails else 0)
