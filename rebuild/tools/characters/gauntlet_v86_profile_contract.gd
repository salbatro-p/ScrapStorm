extends SceneTree
const Player=preload("res://gameplay/player.gd")
var checks:=0
var fails:=0
func _initialize(): call_deferred("run")
func check(ok:bool,label:String):
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func frames(n:int):
 for i in n:await physics_frame
func run():
 var stage:=Node3D.new();root.add_child(stage)
 var p:=Player.new();stage.add_child(p);p.active=true;await frames(5)
 var mesh_nodes:=p.gear_model.find_children("*","MeshInstance3D",true,false)
 check(mesh_nodes.size()==17,"five-digit geometry has 17 rigid mesh owners")
 var names:=[]
 for n in p.gear_model.find_children("*","Node3D",true,false):names.append(str(n.name))
 for i in range(1,5):
  for joint in ["Base","Tip","Distal"]:
   var target:String="Finger."+str(i)+"."+str(joint)
   # Godot glTF name sanitization replaces the dots with underscores.
   check(names.has(target) or names.has(target.replace(".","_")),"digit articulated "+target)
 for clip in ["Idle","Strike","Magnet","Pulse","Shield"]:
  check(p.gear_animation.has_animation(clip),"retained clip "+clip)
  p.gear_animation.play(clip);p.gear_animation.seek(p.gear_animation.get_animation(clip).length*0.51,true)
  var stamp:float=p.gear_animation.current_animation_position
  var ids:=[]
  var transforms:=[]
  for n in mesh_nodes:ids.append(n.get_instance_id());transforms.append(n.transform)
  check(p.set_gear_render_profile(true),"quality to performance "+clip)
  check(p.set_gear_render_profile(false),"performance to quality "+clip)
  var exact:=is_equal_approx(p.gear_animation.current_animation_position,stamp)
  for j in mesh_nodes.size():exact=exact and ids[j]==mesh_nodes[j].get_instance_id() and transforms[j].is_equal_approx(mesh_nodes[j].transform)
  check(exact,"profile keeps live geometry nodes and exact pose "+clip)
 # Mismatched profile should not partially replace primary meshes.
 var original:=[]
 for n in mesh_nodes:original.append(n.mesh)
 var unexpected:=MeshInstance3D.new();unexpected.name="Unexpected";unexpected.mesh=BoxMesh.new();p.gear_model.add_child(unexpected)
 check(not p.set_gear_render_profile(true),"reject extra live mesh")
 var remained:=true
 for j in mesh_nodes.size():remained=remained and original[j]==mesh_nodes[j].mesh
 check(remained and not p.gear_mobile,"no primary mesh swaps on rejection")
 unexpected.free()
 check(p.set_gear_render_profile(true) and p.set_gear_render_profile(false),"valid switch recovers after mismatch")
 print("GAUNTLET_V86_PROFILE_CONTRACT ",checks-fails,"/",checks);quit(1 if fails else 0)
