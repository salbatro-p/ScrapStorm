extends SceneTree
const System=preload("res://world/inertia_anchor_system.gd")
const Player=preload("res://gameplay/player.gd")
var sys
var player
var checks:=0
var fails:=0
var events:Array=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func box(at:Vector3,size:Vector3)->void:
 var body:=StaticBody3D.new();body.collision_layer=1;root.add_child(body);body.position=at
 var s:=BoxShape3D.new();s.size=size;var c:=CollisionShape3D.new();c.shape=s;body.add_child(c)
func wait_align(id:String)->bool:
 for i in range(1100):
  if sys.aligned(id):return true
  await physics_frame
 return false
func go_to_z(z:float)->bool:
 player.touch_move=Vector2(0,-1)
 for i in range(900):
  if player.global_position.z<=z:player.touch_move=Vector2.ZERO;await ticks(4);return true
  if player.global_position.y<-.45:player.touch_move=Vector2.ZERO;return false
  await physics_frame
 player.touch_move=Vector2.ZERO;return false
func return_to_z(z:float)->bool:
 player.touch_move=Vector2(0,1)
 for i in range(900):
  if player.global_position.z>=z:player.touch_move=Vector2.ZERO;await ticks(4);return player.is_on_floor()
  if player.global_position.y<-.45:player.touch_move=Vector2.ZERO;return false
  await physics_frame
 player.touch_move=Vector2.ZERO;return false

func run()->void:
 root.size=Vector2i(1280,720)
 box(Vector3(0,-.3,33),Vector3(48,.6,34))
 box(Vector3(0,-.3,-5.5),Vector3(48,.6,19))
 box(Vector3(0,-.3,-43),Vector3(48,.6,26))
 sys=System.new();root.add_child(sys);sys.setup()
 sys.anchor_accepted.connect(func(id,seconds):events.append(["accepted",id,seconds]))
 sys.anchor_rejected.connect(func(id,reason):events.append(["rejected",id,reason]))
 sys.anchor_released.connect(func(id):events.append(["released",id]))
 sys.crossing_verified.connect(func(id):events.append(["crossed",id]))
 player=Player.new();root.add_child(player);player.global_position=Vector3(0,.15,19);player.active=true;sys.set_observer(player);await ticks(9)
 check(player.is_on_floor(),"actual character grounded on initial dock")
 check(sys.bridges.size()==2 and sys.stations.size()==4,"two independent physical bridge bodies and four actual bank stations")
 var a:StandardMaterial3D=sys._deck_status_materials.intake
 var b:StandardMaterial3D=sys._deck_status_materials.return
 check(a!=b and a.albedo_color==Color("#bf9a62") and b.albedo_color==Color("#bf9a62"),"two independent unlatched status materials")
 for id in ["intake","return"]:
  var count:=0
  for node in sys.bridges[id].body.get_children():
   if node is MeshInstance3D and node.material_override==sys._deck_status_materials[id]:count+=1
  check(count==6,id+" status on existing two rail trims and four seam meshes")
 check(not sys.try_anchor("fake") and sys.held_id=="","unknown device rejected")
 check(not sys.try_anchor("intake") and events[-1]==["rejected","intake","align"],"misaligned bridge rejected")
 var body:AnimatableBody3D=sys.bridges.intake.body
 var x:=body.global_position.x;await ticks(30)
 check(absf(body.global_position.x-x)>.5,"actual animated body changed position")
 sys.set_physics_process(false);var paused:=body.global_position;await ticks(20)
 check(body.global_position.is_equal_approx(paused),"pause freezes mechanism")
 sys.set_physics_process(true)
 check(await wait_align("intake"),"physical deck arrived in alignment")
 var before:Vector3=body.global_position
 sys.hold_seconds=2.0
 check(sys.try_anchor("intake") and sys.held_id=="intake","exact aligned action accepted")
 check(a.albedo_color==Color("#72dabf") and b.albedo_color==Color("#bf9a62"),"only actual held path illuminates")
 for profile in ["balanced","quality","performance"]:
  sys.set_profile(profile)
  check(a.albedo_color==Color("#72dabf") and b.albedo_color==Color("#bf9a62"),profile+" never loses state")
 await ticks(3)
 check(before.distance_to(body.global_position)<.15,"no snap at accepted anchor")
 check(not sys.try_anchor("intake"),"no duplicate active anchor")
 check(await go_to_z(11.8) and player.is_on_floor(),"actual movement onto anchored deck")
 var board:Vector3=player.global_position;var anchored_x:=body.global_position.x
 await ticks(130)
 check(sys.hold_left<=0 and sys.held_id=="intake" and body.global_position.x==anchored_x,"expired but occupied deck remains stable")
 check(a.albedo_color==Color("#72dabf"),"occupied safety hold retains actual visible state")
 check(player.global_position.distance_to(board)<.20 and player.is_on_floor(),"actor is not moved, crushed or dropped on expiry")
 check(not sys.try_anchor("return") and events[-1]==["rejected","return","occupied"],"cannot abandon occupied bridge")
 check(await go_to_z(2.9) and player.is_on_floor(),"walked all the way across first gap")
 check(sys.crossed("intake") and sys.held_id=="","actual far-bank crossing verified, expired deck released")
 check(a.albedo_color==Color("#bf9a62"),"release restores original path state")
 check(events.filter(func(e):return e[0]=="crossed" and e[1]=="intake").size()==1,"first crossing rewarded once")
 check(await go_to_z(-12.0) and player.is_on_floor(),"walked middle dock to second bridge")
 sys.hold_seconds=sys.DEFAULT_HOLD
 check(await wait_align("return"),"second physical bridge aligns")
 check(sys.try_anchor("return"),"second real anchor accepted")
 check(b.albedo_color==Color("#72dabf") and a.albedo_color==Color("#bf9a62"),"second path independently illuminated")
 check(await go_to_z(-31.1) and player.is_on_floor(),"walked second gap with ordinary movement")
 check(sys.crossed("return") and sys.crossed("intake"),"both bridge crossings real")
 check(events.filter(func(e):return e[0]=="crossed").size()==2,"exactly two verification signals")
 # Far-bank station uses the same already-known mechanism and never
 # grants an additional crossing reward on the reverse traversal.
 await ticks(520)
 check(await wait_align("return_north") and sys.try_anchor("return_north"),"opposite bank station locks same actual return bridge")
 check(await return_to_z(-13.6),"ordinary native movement safely returns to middle court")
 check(events.filter(func(e):return e[0]=="crossed").size()==2,"reverse crossing cannot duplicate reward")
 sys.set_language("ar");await ticks(8)
 check(sys._labels.return.font!=null and sys._labels.return.text_direction==TextServer.DIRECTION_RTL,"localized mechanism label")
 check(player.health==player.max_health,"no damage from accepted bridge use")
 print("ANCHOR_SIGNAL_GATE ",checks-fails,"/",checks," final=",player.global_position," events=",JSON.stringify(events))
 quit(1 if fails else 0)
