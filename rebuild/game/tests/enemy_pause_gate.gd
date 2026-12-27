extends SceneTree
## Integration fixture: actual scene/actions and normal hostile AI, not forced attack.
const Main=preload("res://main.tscn")
const Enemy=preload("res://gameplay/enemy.gd")
var game
var checks:=0
var fails:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func _initialize()->void:call_deferred("run")
func freeze_check(foe:ScrapEnemy,expected:String,label:String)->void:
 var remaining:=foe._remaining;var lock:=foe._locked_target;var pos:=foe.global_position;var health:float=game.player.health
 var style:=foe.attack_style;var pose:=foe._animation.current_animation_position if is_instance_valid(foe._animation) else 0.0
 await ticks(60)
 check(game.state==expected and not game.player.active and bool(game.player.get_meta("simulation_suspended",false)),label+" state")
 check(foe.state==Enemy.State.WINDUP and foe._remaining==remaining and foe.attack_style==style and foe._locked_target==lock,label+" committed prediction unchanged")
 check(foe.global_position.is_equal_approx(pos) and game.player.health==health,label+" physics and health unchanged")
 if is_instance_valid(foe._animation):check(is_equal_approx(foe._animation.current_animation_position,pose),label+" pose frozen")
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 game._action("new_game");await ticks(8)
 if game.state=="cinematic":game._action("cinematic_skip");await ticks(8)
 if game.state=="chapter":game._action("chapter_begin")
 await ticks(20)
 check(game.state=="play","production chapter entered")
 var foe:ScrapEnemy=game._spawn_enemy("patrol",game.player.global_position+Vector3(0,0,-4.5))
 for i in range(300):
  if foe.state==Enemy.State.WINDUP:break
  await physics_frame
 check(foe.state==Enemy.State.WINDUP,"normal AI commits a real attack")
 if foe.state!=Enemy.State.WINDUP:
  game.queue_free();await process_frame;quit(1);return
 var health:float=game.player.health
 var timer:=foe._remaining
 game._action("pause");await freeze_check(foe,"pause","Pause")
 game._action("archive");await freeze_check(foe,"archive","Signal Archive")
 game._action("archive_back");game._action("settings");await freeze_check(foe,"settings","Settings")
 game._action("settings_back");game._action("shop");await freeze_check(foe,"shop","Workshop")
 check(foe._remaining==timer,"no cumulative time loss through four screens")
 game._action("resume");await ticks(3)
 check(game.state=="play" and game.player.active and not bool(game.player.get_meta("simulation_suspended",true)),"resume releases simulation")
 check(foe._remaining<timer and foe.state==Enemy.State.WINDUP and game.player.health==health,"original warning resumes without early hit")
 for i in range(180):
  if foe.state in [Enemy.State.ACTIVE,Enemy.State.RECOVER]:break
  await physics_frame
 check(foe.state in [Enemy.State.ACTIVE,Enemy.State.RECOVER] and foe._hit_committed,"original attack commits naturally after warning")
 check(game.player.health<health,"standing in committed attack still incurs damage")
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame
 print("ENEMY_PAUSE_GATE ",checks-fails,"/",checks)
 quit(1 if fails else 0)
