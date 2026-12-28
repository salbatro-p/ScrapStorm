extends SceneTree
const Main=preload("res://main.tscn")
const World=preload("res://world/world.gd")
const Player=preload("res://gameplay/player.gd")
const Enemy=preload("res://gameplay/enemy.gd")
const Anchor=preload("res://world/inertia_anchor_system.gd")
var game
var checks:=0
var failures:Array[String]=[]
var events:Array=[]
var defeated_count:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures.append(label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func wait_state(wanted:String)->bool:
 for i in range(1000):
  if game.state==wanted:return true
  await process_frame
 return false
func make_enemy(kind:String,player:Node3D,at:Vector3,recovery:Vector3,policy:bool)->Node3D:
 var e=Enemy.new();e.position=at;e.configure(kind,player,1.0)
 if policy and e.has_method("set_cinder_edge_policy"):
  var gaps:Array[Vector2]=[]
  for row:Dictionary in Anchor.LAYOUT:gaps.append(Vector2(float(row.far_z),float(row.near_z)))
  e.set_cinder_edge_policy(true,recovery,gaps)
 root.add_child(e)
 e.defeated.connect(func(_e:Node3D,_reward:int):defeated_count+=1)
 if e.has_signal("cinder_void_resolution"):e.cinder_void_resolution.connect(func(n:Node3D,k:String):events.append({"kind":str(n.kind),"resolution":k,"health":n.health,"position":str(n.global_position)}))
 return e
func run()->void:
 var negative:bool="--legacy-void-negative" in OS.get_cmdline_user_args()
 # Exact Main story fixture: actual world/AI/colliders, isolated save profile.
 game=Main.instantiate();root.add_child(game);await process_frame
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);game.hud.action.emit("cinder_begin",null)
 check(await wait_state("cinematic"),"Cinder actual world")
 game.hud.action.emit("cinematic_skip",null);game.hud.action.emit("chapter_begin",null)
 check(await wait_state("play"),"actual chapter17 play")
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 var before_scrap:int=game.campaign.scrap;var before_progress:int=game.campaign.progress
 # Independent negative test setup places a foe over an actual open trench.
 # No subsequent transform, health or mission write.
 var lost=game._spawn_enemy("erased",Vector3(25,.15,10))
 check(is_instance_valid(lost),"spawn actual test foe above unsupported Cinder trench")
 await ticks(100)
 if negative:
  check(is_instance_valid(lost) and lost.global_position.y<-8.0 and lost.is_in_group("enemy"),"legacy persistent falling enemy reproduced")
  if is_instance_valid(lost):print("LEGACY_VOID_Y ",lost.global_position.y)
  game.queue_free();game=null;await process_frame;OS.delay_msec(700);await process_frame
  print("CINDER_VOID_NEGATIVE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if failures else 0);return
 check(not is_instance_valid(lost),"voided normal foe removed from active simulation")
 check(game.campaign.scrap==before_scrap and game.campaign.progress==before_progress,"no void loot or objective grant")
 # Use a supported original boss recovery pad; start the test over open gap
 # to exercise the emergency branch without weakening boss or ward.
 var boss=make_enemy("gyrekeeper",game.player,Vector3(25,.15,-22),Vector3(0,.15,-45),true)
 var bhp:float=boss.health
 check(boss.is_boss and boss.guarded,"real guarded boss")
 await ticks(130)
 check(is_instance_valid(boss) and boss.global_position.y>-.5,"boss emergency recovery has physical solid floor")
 check(is_equal_approx(boss.health,bhp) and boss.guarded and defeated_count==0,"recovery retains HP and guard, not boss victory")
 check(events.filter(func(e):return e.resolution=="boss_recovered").size()==1,"exactly one authored recovery witness")
 print("CINDER_VOID_EVENTS ",JSON.stringify(events))
 boss.queue_free()
 game.queue_free();game=null;await process_frame;await process_frame
 # Separate real physics setup for voluntary edge steering at actual deck-like
 # geometry. Use world builder to keep the real gap dimensions and collider.
 var world=World.new();world.graphics_profile="performance";root.add_child(world);world.build_sector(8,false,false,false,true)
 var player=Player.new();root.add_child(player);player.global_position=Vector3(25,.15,17.5);player.active=true
 world.inertia_system.set_observer(player)
 # Player remains on a real bank; the enemy tries to approach from opposite
 # dry deck across the 12m gap. No position overrides after fixture start.
 var foe=make_enemy("erased",player,Vector3(25,.15,1.8),Vector3(25,.15,1.8),true)
 var min_y:=INF;var max_z:=-INF
 for i in range(600):
  await physics_frame
  if not is_instance_valid(foe):break
  min_y=minf(min_y,foe.global_position.y);max_z=maxf(max_z,foe.global_position.z)
 check(is_instance_valid(foe) and min_y>-.35,"voluntary AI does not fall when chasing across gap")
 check(max_z<=4.1,"normal foe brakes at existing dry edge")
 print("CINDER_EDGE_WITNESS ",JSON.stringify({"min_y":min_y,"max_z":max_z,"alive":is_instance_valid(foe)}))
 if is_instance_valid(foe):foe.queue_free()
 player.queue_free();world.queue_free();await process_frame;OS.delay_msec(700);await process_frame
 print("CINDER_VOID_POLICY_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if failures else 0)
