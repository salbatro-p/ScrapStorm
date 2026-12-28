extends SceneTree
## Isolated enemy diagnostic, using real Player input and enemy physics. Test
## setup selects a controlled clear combat court and delays the first attack;
## full campaign gates separately verify unseeded encounters without overrides.
const Main=preload("res://main.tscn")
const Enemy=preload("res://gameplay/enemy.gd")
var game;var boss:ScrapEnemy;var checks:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l)
 if not ok:fails.append(l)
func ticks(n:int)->void:
 for i in n:await physics_frame
func setup()->void:
 game.campaign.restore({"version":1,"chapter":19,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game._start_chapter();await ticks(8);game._action("chapter_begin");await ticks(8)
 boss=game.active_boss;boss.set_physics_process(false)
 game.player.global_position=Vector3(-7,.15,-48);game.player.velocity=Vector3.ZERO
 boss.global_position=Vector3(7,.15,-48);boss.velocity=Vector3.ZERO
 await ticks(8);boss._enter_seek();boss._cooldown=3.0;boss.set_physics_process(true)
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(6)
 await setup()
 check(is_instance_valid(boss) and boss.kind=="palimpsest" and boss._sweep_voice.bus=="Cues","original boss and independently mixed cues")
 var p0:Vector3=game.player.global_position;game.player.touch_move=Vector2(0,1)
 await ticks(61);game.player.touch_move=Vector2.ZERO
 var bias:float=boss._palimpsest_lateral_bias;var elapsed:float=boss._palimpsest_pattern_time
 print("PATTERN_REAL ",bias," elapsed ",elapsed," travel ",game.player.global_position.distance_to(p0)," state ",boss.state)
 check(game.player.global_position.distance_to(p0)>2.5 and elapsed>.65 and absf(bias)>.55 and boss.state==Enemy.State.SEEK,"actual established lateral motion observed only during Seek")
 var direction:Vector3=game.player.global_position-boss.global_position;direction.y=0;direction=direction.normalized()
 var candidate:Dictionary=boss._select_attack(10.0)
 check(candidate.get("style")=="sweep","actual distinctive signature selection")
 boss._begin_attack(candidate,direction)
 check(boss._sweep_sign==signf(bias) and boss._cone.visible and not boss._sweep_core.visible,"learned direction selected before visible windup")
 var selected:float=boss._sweep_sign;var locked:Vector3=boss._attack_direction;var hp:float=game.player.health
 game.player.touch_move=Vector2(0,-1);await ticks(29);game.player.touch_move=Vector2.ZERO
 check(boss.state==Enemy.State.WINDUP and boss._sweep_sign==selected and boss._attack_direction==locked and boss._palimpsest_lateral_bias==bias,"reversal during warning cannot steer committed attack")
 check(game.player.health==hp,"no early damage in original telegraph window")
 game._action("pause");var remaining:float=boss._remaining;await ticks(60)
 check(boss._remaining==remaining and game.player.health==hp,"pause freezes the learned attack")
 game._action("resume")
 for i in range(150):
  if boss.state==Enemy.State.ACTIVE:break
  await physics_frame
 check(boss.state==Enemy.State.ACTIVE and boss._sweep_core.visible and boss._sweep_sign==selected,"real sweep uses locked direction and visible signature")
 var angle:float=boss._sweep_prev_angle;await ticks(25)
 check(absf(boss._sweep_prev_angle-angle)>.3 and boss._attack_direction==locked,"actual angular movement remains locked")
 boss.stagger(.6);await ticks(4)
 check(not boss._sweep_core.visible and not boss._guide.visible,"stagger removes both visual layers")
 await setup()
 # Real loss of line of sight: physical panel introduced only in diagnostic.
 game.player.touch_move=Vector2(0,1);await ticks(55);game.player.touch_move=Vector2.ZERO
 var prior:float=boss._palimpsest_pattern_time
 var wall:=StaticBody3D.new();wall.collision_layer=1;wall.collision_mask=0
 var shape:=BoxShape3D.new();shape.size=Vector3(.8,5,26);var collider:=CollisionShape3D.new();collider.shape=shape;wall.add_child(collider);game.live.add_child(wall);wall.position=Vector3(0,2.5,-47)
 await ticks(16)
 check(prior>.65 and boss._palimpsest_pattern_time==0.0 and not boss._line_of_sight(game.player.global_position),"real occlusion clears observed trend")
 wall.queue_free()
 print("PALIMPSEST_PATTERN_GATE ",checks-fails.size(),"/",checks," failures=",JSON.stringify(fails))
 if is_instance_valid(boss._sweep_voice):boss._sweep_voice.stop();boss._sweep_voice.stream=null
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 if is_instance_valid(game.fx):
  for item in game.fx.audio_voices:
   if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout;game.queue_free();game=null;boss=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
