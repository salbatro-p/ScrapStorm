extends SceneTree
const Prism=preload("res://world/prism_link_system.gd")
const Layout=preload("res://world/meridian_prism_layout.gd")
var scene:Node3D
var prism
var checks:=0
var fails:=0
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func _initialize()->void:call_deferred("run")
func physical_block(a:Vector3,b:Vector3)->StaticBody3D:
 var wall:=StaticBody3D.new();wall.collision_layer=1;wall.collision_mask=2
 var s:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(4,4,.5);s.shape=box;wall.add_child(s)
 scene.add_child(wall);wall.global_position=(a+b)*.5;wall.look_at(b,Vector3.UP);return wall
func run()->void:
 scene=Node3D.new();root.add_child(scene);prism=Prism.new();scene.add_child(prism);prism.setup();await ticks(5)
 check(prism.stations.size()==3 and prism.beams.size()==6,"three real control nodes and bounded reusable visible beams")
 var solved:=0
 for a in range(3):
  for b in range(3):
   for c in range(3):
    # Exhaustive isolated truth-table fixture; normal turn animation below.
    prism.orientations={"a":a,"b":b,"c":c,"ward":0}
    prism.refresh_route()
    var expected:=a==1 and b==2 and c==0
    check(prism.solved==expected,"actual physical path for "+str([a,b,c]))
    if prism.solved:solved+=1
 check(solved==1,"only one continuous route of 27 choices")
 prism.setup();await ticks(4)
 check(prism.request_turn("missing")=="missing" and prism.request_turn("ward")=="missing","unknown and battle-only stations rejected")
 check(prism.request_turn("a")=="started" and prism.request_turn("a")=="busy","actual rotor turn starts once")
 var original:float=prism.rotors.a.rotation.y
 await ticks(10)
 check(prism.turns.has("a") and prism.orientations.a==0 and absf(prism.rotors.a.rotation.y-original)>.03,"visible rotation before actual state commit")
 check(prism.route_segments.size()==1,"disconnected outgoing beam during turn")
 var hold:float=prism.turns.a.elapsed;var angle:float=prism.rotors.a.rotation.y
 prism.set_physics_process(false);await ticks(30)
 check(prism.turns.a.elapsed==hold and prism.rotors.a.rotation.y==angle,"pause freezes actual rotor")
 prism.set_physics_process(true);await ticks(30)
 check(prism.orientations.a==1 and not prism.turns.has("a") and "b" in prism.powered_ids,"first correct route energizes B")
 for i in 2:
  check(prism.request_turn("b")=="started","B actual cycle "+str(i));await ticks(35)
 check(prism.orientations.b==2 and "c" in prism.powered_ids,"B redirects actual path toward C")
 for i in 2:
  check(prism.request_turn("c")=="started","C actual cycle "+str(i));await ticks(35)
 check(prism.solved and prism.route_segments.size()==4 and "receiver" in prism.powered_ids,"all four visible linked segments reach receiver")
 var wall:=physical_block(Layout.POINTS.b,Layout.POINTS.c);await ticks(18)
 check(not prism.solved and not "receiver" in prism.powered_ids,"inserted real wall interrupts continuous link")
 var seg:Dictionary=prism.route_segments.back()
 check(not bool(seg.clear) and seg.b.distance_to(Layout.POINTS.c)>3.0,"visible segment ends at actual collision")
 check(not prism.seal_route(),"cannot verify blocked route")
 wall.queue_free();await ticks(18)
 check(prism.solved and prism.seal_route(),"physically restored route permits one verification")
 check(prism.request_turn("a")=="locked" and not prism.seal_route(),"verified route sealed against duplicate commit")
 prism.setup(true,true);await ticks(4)
 check(prism.solved and prism.sealed and not prism.ward_open and prism.stations.size()==4,"restored circuit and local ward in arena")
 check(prism.request_turn("ward")=="started","same ability redirects ward")
 await ticks(35)
 check(prism.ward_open and prism.orientations.ward==1 and prism.ward_remaining>6.0,"actual ward receives powered connection for bounded window")
 var wardtime:float=prism.ward_remaining
 prism.set_physics_process(false);await ticks(60)
 check(prism.ward_remaining==wardtime and prism.ward_open,"arena exposure timer pauses")
 prism.set_physics_process(true)
 wall=physical_block(Layout.POINTS.ward,Layout.POINTS.ward_receiver);await ticks(18)
 check(not prism.ward_open,"physical wall protects ward receiver")
 wall.queue_free();await ticks(18);check(prism.ward_open,"restored clear connection exposes ward again")
 await ticks(480)
 check(not prism.ward_open and prism.orientations.ward==2,"bounded exposure expires and visible output turns away")
 prism.set_language("ar");check(prism.labels.ward.text.contains("حاجز") and prism.labels.ward.text_direction==TextServer.DIRECTION_RTL,"localized world affordance")
 scene.queue_free();await process_frame;OS.delay_msec(300);await process_frame
 print("PRISM_SYSTEM_GATE ",checks-fails,"/",checks," truth_table_solved=",solved)
 quit(1 if fails else 0)
