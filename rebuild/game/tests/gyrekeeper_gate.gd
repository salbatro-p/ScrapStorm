extends SceneTree
## Actual production ward and authored model, plus controlled native combat
## fixtures for lane hit geometry. Full unseeded defeat is a separate route.
const Main=preload("res://main.tscn")
const Enemy=preload("res://gameplay/enemy.gd")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var boss:ScrapEnemy
var checks:=0
var fails:=0
var baseline:Dictionary
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func action(id:String,v:Variant=null)->void:game.hud.action.emit(id,v)
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 game.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-game.player.yaw,-PI,PI)/.003,-(asin(clampf(d.y,-1,1))-game.player.pitch)/.003))
func setup(combat:bool=false)->void:
 game.campaign.restore(baseline)
 game._start_chapter();await ticks(8);action("chapter_begin");await ticks(8)
 boss=game.active_boss
 if is_instance_valid(boss):
  boss.set_physics_process(false)
  if combat:
   # Only this reproducible isolated attack fixture chooses start poses.
   game.player.global_position=Vector3(0,.15,-34);game.player.velocity=Vector3.ZERO
   boss.global_position=Vector3(0,.15,-42);boss.velocity=Vector3.ZERO
   await ticks(9)
func start_lane()->void:
 boss._enter_seek();boss._cooldown=0
 var attack:Dictionary=boss._select_attack(8.0)
 check(attack.style=="piston","phase-one signature is distinct")
 boss._begin_attack(attack,Vector3.BACK);boss.set_physics_process(true)
func wait_active()->bool:
 for i in range(160):
  if boss.state==Enemy.State.ACTIVE:return true
  await physics_frame
 return false
func blocker(at:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0
 var c:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=Vector3(4,2.8,.8)
 c.shape=s;b.add_child(c);game.world.add_child(b);b.global_position=at
 return b
func run()->void:
 root.size=Vector2i(1280,720)
 var source:=OS.get_environment("SCRAPSTORM_CINDER_SAVE");var hash:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.chapter==17,"actual chapter reached through prior physical bridges")
 baseline=c.snapshot();baseline.graphics="performance";baseline.camera="fpp"
 game=Main.instantiate();root.add_child(game);await ticks(6);await setup()
 check(is_instance_valid(boss) and boss.kind=="gyrekeeper" and boss.is_boss,"production Chapter18 spawns original guardian")
 if not is_instance_valid(boss) or boss.kind!="gyrekeeper":quit(2);return
 check(boss.visual_source=="res://assets/characters/mobile/gyrekeeper.glb" and boss._animation!=null and boss._animation.get_animation_list().size()>=5,"native packed original and five animated clips")
 check(boss.guarded and boss.guard_status=="inertia_ward" and boss._guard_shell.visible,"actual visible closed ward")
 boss.take_damage(100,Vector3.FORWARD);check(is_equal_approx(boss.last_damage_applied,18),"closed ward reduces damage 82%")
 var sys=game.world.inertia_system
 check(sys.ward_enabled and is_instance_valid(sys.ward_visual),"actual moving north actuator")
 var min_angle:float=sys.ward_visual.rotation.z;var max_angle:=min_angle
 for i in range(90):
  await physics_frame
  min_angle=minf(min_angle,sys.ward_visual.rotation.z);max_angle=maxf(max_angle,sys.ward_visual.rotation.z)
 check(max_angle-min_angle>.50,"actual actuator traverses angular range rad="+str(max_angle-min_angle))
 var target:Vector3=sys.target_position("ward")
 aim(target+Vector3.UP*8);await ticks(2);var energy:float=game.player.energy;action("inertia")
 check(sys.held_id=="" and absf(game.player.energy-energy)<.001,"bad aim cannot open ward")
 for i in range(4):aim(target);await ticks(2)
 for i in range(600):
  if sys.aligned("ward"):break
  await physics_frame
 energy=game.player.energy;action("inertia")
 check(sys.held_id=="ward" and boss.inertia_exposed and not boss.guarded and not boss._guard_shell.visible,"actual player action anchors ward and exposes guardian")
 var expected_cost:=14.0-(3.0 if game.campaign.cinder_decision=="cadence" else 0.0)
 check(absf(energy-game.player.energy-expected_cost)<.05,"ward uses one Anchor cost including earned cadence discount")
 boss.take_damage(100,Vector3.FORWARD);check(is_equal_approx(boss.last_damage_applied,100),"opened ward full damage")
 var remaining:float=sys.hold_left;var pose:float=sys.ward_visual.rotation.z
 action("pause");await ticks(75);check(sys.hold_left==remaining and sys.ward_visual.rotation.z==pose and boss.inertia_exposed,"pause freezes actual actuator hold")
 action("resume");await ticks(490)
 check(sys.held_id=="" and not boss.inertia_exposed and boss.guarded and boss._guard_shell.visible,"expiry physically restores ward")
 await setup(true);var hp:float=game.player.health
 start_lane();check(boss._lane.visible and boss._sweep_voice.stream!=null and boss._sweep_voice.stream.resource_path.ends_with("gyre_warning.wav"),"actual warning lane and spatial mechanical cue")
 await ticks(45);check(boss.state==Enemy.State.WINDUP and game.player.health==hp,"no damage during telegraph")
 check(await wait_active(),"piston commits")
 await ticks(8)
 var hit:float=hp-game.player.health
 check(is_equal_approx(hit,26.0) and boss._hit_committed,"stationary lane hit exactly once")
 await ticks(25);check(game.player.health==hp-hit,"no duplicate hit after commit")
 await setup(true);hp=game.player.health
 var wall:=blocker(Vector3(0,1.4,-38.0));await ticks(4)
 start_lane();check(boss._piston_length()<4.0 and boss._piston_length()>3.0,"visual and physical lane clipped at actual wall")
 check(await wait_active(),"blocked lane still commits")
 await ticks(10);check(game.player.health==hp,"physical wall prevents damage")
 wall.queue_free();await ticks(4)
 await setup(true);hp=game.player.health
 start_lane();await ticks(12)
 game.player.touch_move=Vector2(1,0);await ticks(38);game.player.touch_move=Vector2.ZERO
 check(absf(game.player.global_position.x)>1.5,"actual lateral dodge moves out of lane")
 check(await wait_active(),"dodged strike commits")
 await ticks(10);check(game.player.health==hp,"actual dodge evades lane")
 await setup(true);hp=game.player.health
 start_lane();await ticks(55);action("shield")
 check(await wait_active(),"shielded lane commits")
 await ticks(9);check(is_equal_approx(hp-game.player.health,5.2),"actual shield reduces piston damage")
 check(FileAccess.get_sha256(source)==hash,"previous earned checkpoint untouched")
 print("GYREKEEPER_GATE ",checks-fails,"/",checks," stationary_hit=",hit)
 game.queue_free();await process_frame;OS.delay_msec(500);quit(1 if fails else 0)
