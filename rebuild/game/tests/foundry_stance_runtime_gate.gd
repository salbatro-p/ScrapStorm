extends SceneTree
const Main=preload("res://main.tscn")
var game;var checks:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in n:await physics_frame
func check(ok:bool,label:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails.append(label)
func run()->void:
 game=Main.instantiate();root.add_child(game);await ticks(6)
 game.campaign.restore({"version":1,"chapter":18,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game._start_chapter();await ticks(8);game.hud.action.emit("chapter_begin",null);await ticks(15)
 for e in get_nodes_in_group("enemy"):e.set_physics_process(false)
 check(game.state=="play" and game.player.foldframe!=null and game.player.is_on_floor(),"real Foldframe chapter")
 game.player.energy_recovery=0.0 # only diagnostic to witness exact charge, not game balance
 game.hud.action.emit("attack_hold",true);game.hud.action.emit("sprint",null);await ticks(2)
 check(game.attack_hold and game.sprint_left>0 and game.player.touch_sprint,"normal held attack and dash begin")
 var e0:float=game.player.energy
 game.hud.action.emit("foldframe",null);await ticks(3)
 check(game.player.foldframe.transitioning() and not game.attack_hold and game.sprint_left==0 and not game.player.touch_sprint,"actual transition start cancels held actions immediately")
 game.hud.action.emit("attack_hold",true);game.hud.action.emit("sprint",null);await ticks(2)
 check(not game.attack_hold and game.sprint_left==0 and absf(game.player.energy-e0)<.01,"runtime rejects stale fold-transition hold/dash without charging")
 await ticks(26)
 check(game.player.foldframe.compact() and absf(game.player.energy-(e0-12.0))<.01,"only Foldframe payment at actual commit")
 var e1:float=game.player.energy
 game.hud.action.emit("attack_hold",true);game.hud.action.emit("sprint",null);await ticks(40)
 check(not game.attack_hold and game.sprint_left==0 and absf(game.player.energy-e1)<.01,"compact direct signals cannot bypass UI or spend energy")
 game.hud.action.emit("foldframe",null);await ticks(3)
 check(game.player.foldframe.transitioning() and not game.attack_hold and game.sprint_left==0,"unfold transition remains safe")
 game.hud.action.emit("sprint",null);game.hud.action.emit("attack_hold",true);await ticks(27)
 check(game.player.foldframe.state=="normal" and not game.attack_hold and absf(game.player.energy-e1)<.01,"no stale hold resumed after unfold")
 game.hud.action.emit("attack_hold",true);game.hud.action.emit("sprint",null);await ticks(2)
 check(game.attack_hold and game.sprint_left>0 and game.player.energy<e1,"new deliberate standing inputs work")
 game.hud.action.emit("attack_hold",false)
 print("FOUNDRY_STANCE_RUNTIME_GATE ",checks-fails.size(),"/",checks," failures=",JSON.stringify(fails))
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 for item in game.fx.audio_voices:
  if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout;game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
