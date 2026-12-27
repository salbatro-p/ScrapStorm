extends SceneTree
## Repeated sector lifecycle/asset integration. Headless CPU/object count only.
const Main=preload("res://main.tscn")
var g
var checks:=0;var failures:=0
var records:=[]
func _initialize()->void:call_deferred("run")
func tick(n:int)->void:
 for i in range(n):await physics_frame
func check(x:bool,label:String)->void:
 checks+=1
 if not x:failures+=1;push_error("FAIL "+label)
func run()->void:
 root.size=Vector2i(1280,720);g=Main.instantiate();root.add_child(g);await tick(8)
 var first_orphans:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
 for i in range(20):
  g.campaign.chapter=[0,2,4,5,9][i%5];g.campaign.progress=0;g.campaign.mode="story";g._start_chapter();await tick(5);g._action("chapter_begin");await tick(120)
  var children:int=g.get_child_count();var nodes:int=root.get_child_count()
  var group:=get_nodes_in_group("enemy")
  check(children==2,"single live + hud at %d"%i)
  for e in group:check(g.live.is_ancestor_of(e),"enemy ownership %d"%i)
  var ds:=get_nodes_in_group("destructible")
  for d in ds:check(g.live.is_ancestor_of(d),"destroyable ownership %d"%i)
  check(g.player.is_on_floor() and g.player.global_position.y>-.1,"stable ground %d"%i)
  check(g.fx.debris.size()<=42 and g.fx.fx_count<=36,"bounded effects %d"%i)
  records.append({"cycle":i+1,"sector":i%5,"node_count":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),"static_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)),"enemy_count":group.size(),"destructibles":ds.size()})
  print("CYCLE ",JSON.stringify(records.back()))
 g.queue_free();await process_frame;await process_frame;OS.delay_msec(850);await process_frame
 var final_orphans:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
 check(final_orphans<=first_orphans+1,"no orphan node accumulation after teardown")
 print("STABILITY_GATE ",checks-failures,"/",checks," orphan_before=",first_orphans," orphan_after=",final_orphans)
 quit(0 if failures==0 else 1)
