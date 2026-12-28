extends SceneTree
const Player=preload("res://gameplay/player.gd")
const Pose=preload("res://gameplay/foldframe_pose.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var p:=Player.new();root.add_child(p);await process_frame
 var pose:=Pose.new();print("bind ",pose.bind(p.hero_actor,p.animation))
 print("rest ",pose.bounds_in_actor())
 for i in 6:
  var mix:=float(i)/5
  pose.apply(mix,.016,false)
  print("POSE ",mix," ",pose.bounds_in_actor())
 for n:MeshInstance3D in p.hero_actor.find_children("*","MeshInstance3D",true,false):
  if n.mesh:print("PART ",n.name," ",p.hero_actor.global_transform.affine_inverse()*n.global_transform*n.mesh.get_aabb())
 for i in 22:
  pose.apply(1.0,1.0/60.0,true)
  if i%5==0:print("WALK ",i," ",pose.bounds_in_actor())
 pose.apply(0,0,false);print("reset ",pose.bounds_in_actor()," animation=",p.animation.active)
 p.queue_free();await process_frame;quit()
