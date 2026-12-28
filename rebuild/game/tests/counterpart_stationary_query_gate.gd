extends SceneTree
const Player=preload("res://gameplay/player.gd")
const Ref=preload("res://tests/counterpart_reference_v49.gd")
const Opt=preload("res://gameplay/counterpart.gd")
var world:Node3D;var actor:CharacterBody3D;var a:RefCounted;var b:RefCounted;var n:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",l);if not ok:fails.append(l)
func solid(pos:Vector3,size:Vector3)->StaticBody3D:
 var body:=StaticBody3D.new();var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;c.shape=box;body.add_child(c);body.collision_layer=1;body.collision_mask=0;world.add_child(body);body.position=pos;return body
func run()->void:
 world=Node3D.new();root.add_child(world);solid(Vector3(0,-.25,0),Vector3(12,.5,12))
 actor=Player.new();actor.position=Vector3(0,.015,0);actor.active=true;world.add_child(actor)
 var g1:=Node3D.new();var g2:=Node3D.new();world.add_child(g1);world.add_child(g2)
 a=Ref.new();b=Opt.new();a.bind(actor,g1,Rect2(-5,-5,10,10));b.bind(actor,g2,Rect2(-5,-5,10,10))
 for i in 20:await physics_frame
 var base:Vector3=actor.global_position
 check(a._swept(base,base) and b._swept(base,base),"actual equal supported point accepted")
 var all:=true;var checked:=0
 for x in range(-5,6):
  for z in range(-5,6):
   var p:=Vector3(x,base.y,z)
   for delta in [Vector3.ZERO,Vector3(.0005,0,0),Vector3(.2,0,.1)]:
    all=all and a._swept(p,p+delta)==b._swept(p,p+delta);checked+=1
 check(all,"actual valid/invalid bounds and submillimetre motions parity "+str(checked))
 var wall:=solid(Vector3(0,1.0,0),Vector3(.70,2,.70))
 for i in 2:await physics_frame
 check(not a._swept(base,base) and not b._swept(base,base),"new physical obstacle in stationary point still rejected")
 wall.queue_free();for i in 4:await physics_frame
 # Same queries on an open floor, alternating A/B order to reduce warm-up bias.
 var samples:Array[Dictionary]=[]
 for i in 12:
  await physics_frame
  for candidate in ([a,b] if i%2==0 else [b,a]):
   var start:=Time.get_ticks_usec();var count:=0
   for j in 700:
    if candidate._swept(base,base):count+=1
   var usec:=float(Time.get_ticks_usec()-start)/700.0
   samples.append({"round":i,"variant":"old" if candidate==a else "new","us":usec,"accepted":count})
 check(samples.all(func(r):return r.accepted==700),"16,800 live stationary queries match")
 var old_us:Array[float]=[];var new_us:Array[float]=[]
 for row in samples:
  if row.variant=="old":old_us.append(row.us)
  else:new_us.append(row.us)
 old_us.sort();new_us.sort()
 print("COUNTERPART_QUERY_GATE ",n-fails.size(),"/",n," old_median_us=",old_us[6]," new_median_us=",new_us[6]," samples=",JSON.stringify(samples)," failures=",JSON.stringify(fails))
 a.reset();b.reset();a=null;b=null;world.queue_free();await process_frame;quit(1 if fails else 0)
