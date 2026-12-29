extends SceneTree
const Survey=preload("res://gameplay/survey_route.gd")
const Tools=preload("res://gameplay/industrial_tools.gd")
var checks:=0
var bad:=0
func ck(x:bool,s:String)->void:
 checks+=1
 if not x:bad+=1
 print("CHECK ","PASS " if x else "FAIL ",s)
func body(parent:Node3D,at:Vector3,dim:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new();b.collision_layer=1;b.collision_mask=0;var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=dim;shape.shape=box;b.add_child(shape);parent.add_child(b);b.position=at;return b
func _initialize()->void:call_deferred("run")
func run()->void:
 var stage:=Node3D.new();root.add_child(stage)
 var floor:=body(stage,Vector3(0,-.15,-4),Vector3(20,.30,20))
 await physics_frame
 var survey:=Survey.new();var space:=stage.get_world_3d().direct_space_state
 var origin:=Vector3(0,.03,0);var goal:=Vector3(0,.03,-10)
 ck(survey.resolve(space,origin,goal,1,[])==goal and survey.mode=="signal","open route heads to actual signal")
 var previous:=survey.scan_count;survey.resolve(space,origin,goal,1,[]);ck(survey.scan_count==previous,"same view does not recast physics")
 var obstacle:=body(stage,Vector3(0,1,-1.55),Vector3(1.4,2,.4));await physics_frame
 survey.age(.6);var via:=survey.resolve(space,origin,goal,1,[])
 ck(survey.mode=="detour" and absf(via.x)>.8 and via.distance_to(origin)<=3.01,"blocked straight path chooses physical side clearance")
 ck(survey.scan_count==previous+1,"periodic recheck after world state changes")
 ck(survey.max_scan_queries<=18,"detour bounded to 18 scene physics queries")
 obstacle.queue_free();await physics_frame;await physics_frame
 survey.age(.6);ck(survey.resolve(space,origin,goal,1,[])==goal and survey.mode=="signal","removed wall restores straight route")
 floor.queue_free();await physics_frame;await physics_frame
 var island:=body(stage,Vector3(0,-.15,.1),Vector3(1.8,.30,1.8));await physics_frame
 survey.clear();survey.resolve(space,origin,goal,2,[])
 ck(survey.mode=="blocked","no walkable support ahead: never promises safe direction")
 ck(survey.max_scan_queries<=18,"void probe budget bounded")
 var left:=Vector3(-1,0,-1);var right:=Vector3(1,0,-1)
 ck(Tools.bearing(Vector3.ZERO,left,Basis.IDENTITY)<0 and Tools.bearing(Vector3.ZERO,right,Basis.IDENTITY)>0,"left/right signed camera bearing")
 var pitch:=Basis(Vector3.RIGHT,.55);ck(absf(Tools.bearing(Vector3.ZERO,Vector3(0,0,-5),pitch))<.001,"camera pitch cannot rotate horizontal guidance")
 print("SURVEY_ROUTE_GATE ",checks-bad,"/",checks," scans=",survey.scan_count," max_queries=",survey.max_scan_queries)
 stage.queue_free();await process_frame;quit(1 if bad else 0)
