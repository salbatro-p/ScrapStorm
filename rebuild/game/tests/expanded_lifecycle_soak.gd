extends SceneTree
## Production lifecycle fixture, deliberately seeded per chapter to exercise all
## seven sectors, not a human campaign or physical-device thermal benchmark.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
var game
var checks:=0
var fails:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1;print("FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func metrics()->Dictionary:
 return {"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),"static_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC))}
func _initialize()->void:call_deferred("run")
func run()->void:
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 var before:=metrics()
 var chapters:=[0,2,4,6,9,10,12,11,13]
 var profiles:=["performance","balanced","quality"]
 var title_samples:Array[Dictionary]=[]
 for cycle in range(72):
  var chapter:int=chapters[cycle%chapters.size()]
  var profile:String=profiles[int(cycle/chapters.size())%profiles.size()]
  var data={"version":1,"chapter":chapter,"ending":"awaken" if chapter>=10 else "","afterlight_decision":"transmit" if chapter>=12 else "","upgrades":{},"graphics":profile,"scrap":52,"has_checkpoint":true}
  check(game.campaign.restore(data),"valid fixture "+str(cycle))
  game._start_chapter();await ticks(5)
  check(game.state=="chapter" and game.live!=null and game.world!=null,"actual load "+str(cycle))
  game._action("chapter_begin");await ticks(10)
  game._action("camera","tpp" if cycle%2 else "fpp");await ticks(34)
  game._action("shield");game.player.touch_move=Vector2(0,-.15);await ticks(20);game.player.touch_move=Vector2.ZERO
  check(game.state=="play" and game.player.is_on_floor(),"actual playable controls "+str(cycle))
  check(game.live.is_ancestor_of(game.player) and game.get_child_count()==2,"single scene ownership "+str(cycle))
  for en in get_nodes_in_group("enemy"):check(game.live.is_ancestor_of(en),"enemy ownership "+str(cycle))
  game._action("pause");game._action("archive");await ticks(4)
  check(game.state=="archive" and not game.player.active,"archive freezes actual simulation "+str(cycle))
  game._action("archive_back");game._action("settings");game._action("graphics",profiles[(profiles.find(profile)+1)%3]);await ticks(3)
  game._action("settings_back");game._action("resume");await ticks(4)
  check(game.state=="play","settings restored gameplay "+str(cycle))
  game._action("pause");game._action("menu");await process_frame;await process_frame;await ticks(4)
  var end:=metrics();title_samples.append(end)
  check(game.state=="menu" and game.live==null and game.world==null and game.player==null,"title releases world "+str(cycle))
  check(get_nodes_in_group("enemy").is_empty() and get_nodes_in_group("destructible").is_empty(),"no stale gameplay nodes "+str(cycle))
  check(end.orphans<=before.orphans+1,"bounded orphans "+str(cycle))
  print("SOAK ",JSON.stringify({"cycle":cycle+1,"chapter":chapter+1,"profile":profile,"title":end}))
 # First full profile cycle warms resources; compare repeated identical title conditions.
 var first:Dictionary=title_samples[26];var last:Dictionary=title_samples.back()
 check(last.nodes<=first.nodes+1,"title node count stable after warmup")
 check(last.resources<=first.resources+40,"bounded resource cache after warmup")
 game.queue_free();await process_frame;await process_frame;OS.delay_msec(850);await process_frame
 var final:=metrics()
 check(final.orphans<=before.orphans+1,"orphan count after root teardown")
 print("EXPANDED_SOAK_GATE ",checks-fails,"/",checks," ",JSON.stringify({"cycles":72,"before":before,"warm":first,"last_title":last,"after_teardown":final}))
 quit(1 if fails else 0)
