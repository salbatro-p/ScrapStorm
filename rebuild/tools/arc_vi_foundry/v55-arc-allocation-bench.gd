extends SceneTree
const Fx=preload("res://gameplay/signal_vfx.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var results:Array=[]
 for profile in ["performance","quality"]:
  for sample in range(4):
   var fx:=Fx.new();fx.profile=profile;root.add_child(fx);fx.set_process(false)
   var timings:Array[float]=[];var rays:Array[Vector3]=[Vector3(5,0,0),Vector3(3,1,-4),Vector3(-6,.4,5),Vector3(.2,2,0),Vector3(11,-2,-8),Vector3(-12,3,8),Vector3(24,0,8),Vector3(30,-2,-2),Vector3(.3,.2,-.4)]
   for i in range(450):
    var before:=Time.get_ticks_usec();var end:Vector3=rays[i%rays.size()];fx.arc(Vector3.ZERO,end,Color("#ffd58a"));timings.append(float(Time.get_ticks_usec()-before));fx._process(1.0)
   timings.sort()
   var row={"profile":profile,"sample":sample,"count":timings.size(),"mean_us":timings.reduce(func(a,b):return a+b,0.0)/timings.size(),"p50_us":timings[timings.size()/2],"p95_us":timings[int(timings.size()*.95)],"p99_us":timings[int(timings.size()*.99)],"active_after":fx.active_count()}
   if "cache_hits" in fx:row.cache_hits=fx.cache_hits;row.cache_misses=fx.cache_misses;row.cache_entries=fx.arc_mesh_cache.size()
   results.append(row);print("ARC_BENCH ",JSON.stringify(row));fx.queue_free();await process_frame
 print("ARC_BENCH_RESULT ",JSON.stringify(results));quit()
