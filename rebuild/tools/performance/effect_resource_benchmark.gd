extends SceneTree
const FX=preload("res://gameplay/effects.gd")
var samples:Array[Dictionary]=[]
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func rounded(v:Vector3)->Array:
 return [snappedf(v.x,.00001),snappedf(v.y,.00001),snappedf(v.z,.00001)]
func mesh_signature(n:MeshInstance3D)->Dictionary:
 var f:PackedVector3Array=n.mesh.get_faces()
 var verts:Array=[]
 for p in f:verts.append(rounded(n.global_transform*p))
 return {"mesh":n.mesh.get_class(),"surfaces":n.mesh.get_surface_count(),"faces":verts,"color":str(n.material_override.albedo_color)}
func run()->void:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256)
 for round in range(22):
  var stage:=Node3D.new();root.add_child(stage)
  var fx:=FX.new();stage.add_child(fx)
  var start:=Time.get_ticks_usec()
  for i in range(15):
   fx.ring(Vector3(i*.7,0,0),2.4,Color("#ffb760"))
   fx.pop(Vector3(i*.7,1,-1.2),Color("#87e3cb"),.6)
  fx.shatter(Vector3(4,0,-2),1.0,Color("#7d674e"),12)
  var spawn_us:=Time.get_ticks_usec()-start
  start=Time.get_ticks_usec()
  var mesh_ids:Dictionary={};var ids_by_class:Dictionary={};var signatures:Array=[];var debris_count:=0
  for c in fx.get_children():
   if c is MeshInstance3D and c.name!="MagneticTether":
    signatures.append(mesh_signature(c));mesh_ids[c.mesh.get_instance_id()]=true
    if not ids_by_class.has(c.mesh.get_class()):ids_by_class[c.mesh.get_class()]={}
    ids_by_class[c.mesh.get_class()][c.mesh.get_instance_id()]=true
   elif c is RigidBody3D:
    var m:MeshInstance3D=c.get_child(1);var collider:CollisionShape3D=c.get_child(0)
    signatures.append({"geometry":mesh_signature(m),"collider":rounded(collider.shape.size),"position":rounded(c.global_position),"velocity":rounded(c.linear_velocity),"angular":rounded(c.angular_velocity),"mass":c.mass})
    mesh_ids[m.mesh.get_instance_id()]=true
    if not ids_by_class.has(m.mesh.get_class()):ids_by_class[m.mesh.get_class()]={}
    ids_by_class[m.mesh.get_class()][m.mesh.get_instance_id()]=true
    debris_count+=1
  var force_mesh_us:=Time.get_ticks_usec()-start
  if signatures.size()!=42 or debris_count!=12:fails.append("unexpected size")
  var raw:=JSON.stringify(signatures)
  if round==0:h.update(raw.to_utf8_buffer())
  var classes:Dictionary={};for k in ids_by_class:classes[k]=ids_by_class[k].size()
  samples.append({"round":round,"spawn_us":spawn_us,"force_mesh_us":force_mesh_us,"distinct_mesh_resources":mesh_ids.size(),"instances":signatures.size(),"mesh_classes":classes})
  stage.queue_free();await process_frame
 print("RESOURCE_BENCH ",JSON.stringify({"signature":h.finish().hex_encode(),"samples":samples,"failures":fails}))
 quit(0 if fails.is_empty() else 1)
