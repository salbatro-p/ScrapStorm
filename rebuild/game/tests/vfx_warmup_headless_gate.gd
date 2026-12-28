extends SceneTree
const Warm=preload("res://gameplay/vfx_warmup.gd")
var checks:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l);if not ok:fails.append(l)
func run()->void:
 var expected:=0
 for profile in ["performance","balanced","quality"]:
  for method in ["gl_compatibility","mobile","forward_plus"]:
   for display in ["headless","X11"]:
    for platform in [true,false]:
     var wanted:bool=profile=="performance" and method=="gl_compatibility" and display=="X11" and platform
     if wanted:expected+=1
     check(Warm.eligible(profile,method,display,platform)==wanted,"precise compatibility eligibility "+profile+"/"+method+"/"+display+"/"+str(platform))
 var w:=Warm.new();var stage:=Node3D.new();root.add_child(stage)
 check(expected==1 and not w.should_prepare("performance"),"headless cannot wait for GPU frame")
 var result:=await w.prepare(stage,"performance")
 check(not result.prepared and stage.get_child_count()==0 and not w.running and not w.prepared,"no actual preview stage or fake prepared result headless")
 print("VFX_WARMUP_HEADLESS ",checks-fails.size(),"/",checks," failures=",JSON.stringify(fails));stage.queue_free();await process_frame;quit(1 if fails else 0)
