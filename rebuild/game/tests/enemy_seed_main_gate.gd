extends SceneTree
const Main=preload("res://main.tscn")
const Enemy=preload("res://gameplay/enemy.gd")
var game
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label)
 print("CHECK ","PASS " if ok else "FAIL ",label)
func frames(k:int)->void:
 for i in k:await physics_frame
func inventory()->Array:
 var out:Array=[]
 for e in get_nodes_in_group("enemy"):
  if not is_instance_valid(e) or not game.live.is_ancestor_of(e):continue
  out.append([e.kind,e.decision_seed,e._orbit_sign,roundi(e.position.x*100.),roundi(e.position.z*100.)])
 out.sort_custom(func(a,b):return a[1]<b[1])
 return out
func run()->void:
 var seen:Dictionary={};var sides:=0
 for i in 700:
  var s:=Enemy.stable_spawn_seed("erased",Vector3(float(i%10),.1,float(i%7)),i)
  seen[s]=true;sides+=s%2
 check(seen.size()==700,"700 distinct authored identities")
 check(sides>=315 and sides<=385,"orbit-side variation retained")
 game=Main.instantiate();root.add_child(game);game.touch_enabled=true;await frames(8)
 game._action("new_game");await frames(8)
 if game.state=="cinematic":game._action("cinematic_skip");await frames(5)
 var first:=inventory()
 check(first.size()>=2,"actual campaign spawn identity exists")
 var junk:Array[Node]=[]
 for i in 137:
  var x:=Node.new();root.add_child(x);junk.append(x)
 game._start_chapter();await frames(10)
 var second:=inventory()
 check(first==second,"same chapter rebuild and unrelated allocation preserve spawn identities")
 var old_seed:=Enemy.stable_spawn_seed("erased",Vector3.ZERO,10)
 check(old_seed!=Enemy.stable_spawn_seed("erased",Vector3.ZERO,11),"duplicate position with different spawn slot has distinct seed")
 check(old_seed!=Enemy.stable_spawn_seed("rust",Vector3.ZERO,10),"different role has distinct seed")
 print("SEED_MAIN_RESULT ",JSON.stringify({"first":first,"second":second,"unique":seen.size(),"orbit_odd":sides}))
 for x in junk:x.queue_free()
 game._release_sector();await frames(3);game.queue_free();await process_frame;OS.delay_msec(400);await process_frame
 print("SEED_MAIN_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)
