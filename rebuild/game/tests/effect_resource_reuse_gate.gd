extends SceneTree
const FX=preload("res://gameplay/effects.gd")
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func run()->void:
 var root3d:=Node3D.new();root.add_child(root3d)
 var fx:=FX.new();root3d.add_child(fx)
 check(fx._ring_geometry==null and fx._pop_geometry==null and fx._debris_geometry==null,"cold resources lazy")
 for i in range(15):
  fx.ring(Vector3(i,0,0),2+float(i)*.01,Color("#ffb760"))
  fx.pop(Vector3(i,1,1),Color("#87e3cb"),.6)
 fx.shatter(Vector3(0,0,-2),1.0,Color("#7d674e"),12)
 var rings:=0;var pops:=0;var fragments:=0;var mesh_ids:Dictionary={}
 for c in fx.get_children():
  if c is MeshInstance3D and c.name!="MagneticTether":
   if c.mesh is TorusMesh:
    rings+=1;check(c.mesh==fx._ring_geometry and c.mesh.rings==32 and c.mesh.ring_segments==6,"ring retains exact mesh settings")
   elif c.mesh is SphereMesh:
    pops+=1;check(c.mesh==fx._pop_geometry and c.mesh.radial_segments==10 and c.mesh.rings==5,"pop retains exact mesh settings")
   mesh_ids[c.mesh.get_instance_id()]=true
  elif c is RigidBody3D:
   fragments+=1
   var m:MeshInstance3D=c.get_child(1);var col:CollisionShape3D=c.get_child(0)
   check(m.mesh==fx._debris_geometry and m.scale.is_equal_approx(col.shape.size),"shared fragment visual exactly tracks physical collider dimensions")
   check(m.mesh.size==Vector3.ONE and is_equal_approx(c.mass,.7) and c.collision_layer==8 and c.collision_mask==1,"original fragment physics retained")
   mesh_ids[m.mesh.get_instance_id()]=true
 check(rings==15 and pops==15 and fragments==12 and mesh_ids.size()==3,"42 instances share exactly three geometry resources")
 check(fx.fx_count==30 and fx.debris.size()==12,"existing effect and debris caps preserved")
 for i in range(90):await process_frame
 check(fx.fx_count==0 and fx.get_children().all(func(c):return not c is MeshInstance3D or c.name=="MagneticTether"),"effect nodes still release after tweens")
 check(is_instance_valid(fx._ring_geometry) and is_instance_valid(fx._pop_geometry),"cache survives transient effect cleanup")
 fx.pop(Vector3.ZERO,Color.WHITE);fx.ring(Vector3.ZERO,1.8,Color.WHITE)
 check(fx.get_children().any(func(c):return c is MeshInstance3D and c.mesh==fx._pop_geometry),"reuse after earlier cleanup")
 var other:=FX.new();root3d.add_child(other)
 check(other._ring_geometry==null and other._pop_geometry==null,"new sector resources lazily isolated")
 for i in range(740):await process_frame
 check(not fx.debris.any(func(d):return is_instance_valid(d)),"fragment cleanup timer still releases bodies")
 root3d.queue_free();await process_frame;OS.delay_msec(350);await process_frame
 print("EFFECT_RESOURCE_REUSE_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)
