extends SceneTree
const World=preload("res://world/world.gd")
func _initialize()->void:call_deferred("run")
func v3(v:Vector3)->Array:return [snappedf(v.x,.00001),snappedf(v.y,.00001),snappedf(v.z,.00001)]
func tf(t:Transform3D)->Array:return [v3(t.basis.x),v3(t.basis.y),v3(t.basis.z),v3(t.origin)]
func shapes(n:Node,rows:Array)->void:
 if n is CollisionShape3D and n.shape!=null:
  var details:Variant={}
  if n.shape is BoxShape3D:details={"size":v3(n.shape.size)}
  elif n.shape is CylinderShape3D:details={"radius":n.shape.radius,"height":n.shape.height}
  elif n.shape is SphereShape3D:details={"radius":n.shape.radius}
  elif n.shape is CapsuleShape3D:details={"radius":n.shape.radius,"height":n.shape.height}
  else:details={"class":n.shape.get_class()}
  rows.append({"xform":tf(n.global_transform),"shape":details,"disabled":n.disabled})
 for c in n.get_children():shapes(c,rows)
func run()->void:
 var w:=World.new();root.add_child(w);w.graphics_profile="performance"
 var all:=[]
 for index in range(9):
  var d:=w.build_sector(index,false,false,false)
  for i in range(3):await physics_frame
  var rows:=[];shapes(w._static,rows)
  var props:=[]
  for body in get_nodes_in_group("destructible"):
   if w.is_ancestor_of(body):
    var ps:=[];shapes(body,ps);props.append({"pos":v3(body.global_position),"shapes":ps})
  var dynamic:=[];if is_instance_valid(w.inertia_system):shapes(w.inertia_system,dynamic)
  var row={"dynamic":dynamic,"index":index,"shapes":rows,"props":props,"spawn":v3(d.spawn),"anchors":d.objective_positions.map(func(v):return v3(v)),"enemies":d.enemy_positions.map(func(v):return v3(v))}
  all.append(row)
 print("CINDER_COLLISION_WITNESS ",JSON.stringify(all))
 w.queue_free();await process_frame;quit(0)
