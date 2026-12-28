extends SceneTree
const Enemy=preload("res://gameplay/enemy.gd")
const Catalog=preload("res://gameplay/enemy_catalog.gd")
class Target extends CharacterBody3D:
 var active:=true
 func take_damage(_v:float,_source:Vector3)->void:pass
var n:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func cross(a:Vector2,b:Vector2)->float:return a.x*b.y-a.y*b.x
func contains(p:Vector2,a:Vector2,b:Vector2,c:Vector2)->bool:
 var v:=cross(b-a,c-a)
 if absf(v)<1e-8:return false
 var x:=cross(b-a,p-a)/v;var y:=cross(c-b,p-b)/v;var z:=cross(a-c,p-c)/v
 return minf(x,minf(y,z))>=-.0000001
func alpha_at(mesh:ArrayMesh,p:Vector2)->Vector2:
 var data:=mesh.surface_get_arrays(0);var vs:PackedVector3Array=data[Mesh.ARRAY_VERTEX];var cs:PackedColorArray=data[Mesh.ARRAY_COLOR]
 var hits:=0;var alpha:=0.0
 for i in range(0,vs.size(),3):
  var a:=Vector2(vs[i].x,vs[i].z);var b:=Vector2(vs[i+1].x,vs[i+1].z);var c:=Vector2(vs[i+2].x,vs[i+2].z)
  if contains(p,a,b,c):hits+=1;alpha=cs[i].a
 return Vector2(hits,alpha)
func mesh_gate(mesh:ArrayMesh,label:String)->void:
 check(mesh.get_surface_count()==1,label+" one surface")
 var data:=mesh.surface_get_arrays(0);var vs:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var area:=0.0
 for i in range(0,vs.size(),3):
  area+=(vs[i+1]-vs[i]).cross(vs[i+2]-vs[i]).length()*.5
  for k in range(3):
   var v:=vs[i+k]
   check(v.y==0.0 and v.x>=-1.0 and v.x<=1.0 and v.z>=-1.0 and v.z<=0.0,label+" inside actual unit lane")
 check(absf(area-2.0)<.00001,label+" exact area and no overdraw")
 var box:=mesh.get_aabb()
 check(is_equal_approx(box.position.x,-1.0) and is_equal_approx(box.position.z,-1.0) and is_equal_approx(box.size.x,2.0) and is_equal_approx(box.size.z,1.0),label+" exact XZ unit lane bounds")
 # Godot expands coplanar mesh AABBs vertically by a tiny epsilon.
 check(box.size.y<.001,label+" coplanar renderer AABB")
 var rng:=RandomNumberGenerator.new();rng.seed=76102
 for i in 600:
  var p:=Vector2(rng.randf_range(-.999,.999),rng.randf_range(-.999,-.001))
  check(alpha_at(mesh,p).x==1.0,label+" one covering triangle for each sample")
 print("LANE_MESH ",label," tris=",vs.size()/3," area=",area)
func run()->void:
 var stage:=Node3D.new();root.add_child(stage)
 var target:=Target.new();target.position=Vector3(0,.015,-6);target.set_meta("graphics_preset","performance");stage.add_child(target)
 var ground:=StaticBody3D.new();ground.collision_layer=1;ground.collision_mask=0;stage.add_child(ground);ground.position=Vector3(0,-.25,0)
 var col:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(50,.5,50);col.shape=sh;ground.add_child(col)
 var foe:=Enemy.new();foe.position=Vector3(0,.015,0);foe.configure("gyrekeeper",target,1.0);stage.add_child(foe);foe.set_physics_process(false)
 await physics_frame
 var attacks:Array=Catalog.get_profile("gyrekeeper").attacks
 var nodes_before:=foe.get_child_count()
 foe._begin_attack(attacks[0],Vector3.FORWARD)
 var lane:MeshInstance3D=foe.get_node("ChargeLane");var piston:=lane.mesh as ArrayMesh
 check(lane.visible and is_equal_approx(lane.scale.x,1.16) and is_equal_approx(lane.scale.z,16.2),"actual piston width and reach")
 check(foe.attack_style=="piston" and foe.state==Enemy.State.WINDUP,"actual piston windup")
 foe._clear_telegraph();check(not lane.visible,"piston interrupt hides tell")
 foe._begin_attack(attacks[1],Vector3.FORWARD)
 var charge:=lane.mesh as ArrayMesh
 check(lane.visible and is_equal_approx(lane.scale.x,2.12) and is_equal_approx(lane.scale.z,8.6*.69),"actual dash swept lane width and travel")
 check(charge!=piston and foe.get_child_count()==nodes_before,"same node different immutable mesh")
 foe._clear_telegraph();check(not lane.visible,"charge interrupt hides tell")
 foe._begin_attack(attacks[0],Vector3.FORWARD);check(lane.mesh==piston,"piston mesh restored when changing attack")
 mesh_gate(piston,"piston");mesh_gate(charge,"charge")
 # Non-color identity: transverse stripe retains same alpha across the width;
 # charge chevron at center and shoulder has different alpha at equal depth.
 var left:=alpha_at(piston,Vector2(-.72,-.18));var right:=alpha_at(piston,Vector2(.72,-.18))
 check(left.y>.60 and is_equal_approx(left.y,right.y),"piston stripe extends across entire visible lane")
 var tip:=alpha_at(charge,Vector2(.06,-.215));var shoulder:=alpha_at(charge,Vector2(.72,-.215))
 check(tip.y>.6 and shoulder.y<.2,"chevron tip clearly differs from shoulder")
 foe._clear_telegraph();stage.queue_free();await process_frame
 print("LANE_LANGUAGE_GATE ",n-fails.size(),"/",n," failures=",JSON.stringify(fails))
 quit(1 if fails.size()>0 else 0)
