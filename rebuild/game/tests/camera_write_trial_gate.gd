extends SceneTree
const Original=preload("res://gameplay/player.gd")
const Trial=preload("res://tests/player_camera_trial.gd")
var a:CharacterBody3D;var b:CharacterBody3D;var n:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:n+=1;print("CHECK ","PASS " if ok else "FAIL ",l);if not ok:fails.append(l)
func setup()->void:
 a=Original.new();b=Trial.new()
 for actor in [a,b]:
  actor.active=false;root.add_child(actor)
func signature(actor:CharacterBody3D)->Array:
 return [actor.spring.spring_length,actor.camera_pivot.position,actor.camera.fov,actor.avatar.visible,actor.first_person_gear.visible,actor.first_person_gear.scale,actor.camera.position.y]
func run()->void:
 setup();await process_frame
 var parity:=true
 for i in 601:
  var k:=float(i%101)/100
  a.camera_blend=k;b.camera_blend=k
  a.active=i%2==0;b.active=a.active
  a._camera_geometry();b._camera_geometry()
  if signature(a)!=signature(b):parity=false
 check(parity,"all 601 camera geometry configurations exact equivalent")
 # Real node setters at stable FPP and TPP, then transitions.
 var metrics:Array[Dictionary]=[]
 for mode in ["fpp","tpp","transition"]:
  for round in 10:
   for actor in ([a,b] if round%2==0 else [b,a]):
    actor.active=false;actor.camera_blend=0.0 if mode=="fpp" else 1.0;actor._camera_geometry()
    var t:=Time.get_ticks_usec()
    for i in 3000:
     if mode=="transition":actor.camera_blend=float(i%101)/100
     actor._camera_geometry()
    metrics.append({"mode":mode,"variant":"old" if actor==a else "trial","round":round,"us":float(Time.get_ticks_usec()-t)/3000.0})
 check(metrics.size()==60,"60 measured actual engine-node write loops")
 print("CAMERA_WRITE_TRIAL ",n-fails.size(),"/",n," metrics=",JSON.stringify(metrics)," failures=",JSON.stringify(fails))
 a.queue_free();b.queue_free();await process_frame;quit(1 if fails else 0)
