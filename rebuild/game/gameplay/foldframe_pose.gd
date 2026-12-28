extends RefCounted
## Prototype articulation of the original rigid-node Saqr rig. No scale
## trick, no new mesh claimed. Rest positions are captured per instance;
## authored original animation resumes when the fold is finished.
var actor:Node3D
var animation:AnimationPlayer
var joints:Dictionary={}
var rest:Dictionary={}
var active:=false
var phase:=0.0
var armor:Node3D
var mobile_profile:=false
var last_mix:=0.0
var modules:Dictionary={}
const MODULE_NAMES:=["Vane_L","Vane_R","Rail_L","Rail_R","Collar_L","Collar_R"]
const JOINT_NAMES:=["heroRig","Head","Torso","Leg_L","Shin_L","Foot_L","Leg_R","Shin_R","Foot_R","Arm_L","Forearm_L","Hand_L","Arm_R","Forearm_R","Hand_R"]
func bind(model:Node3D,anim:AnimationPlayer,mobile:bool=false)->bool:
 if not is_instance_valid(model) or not is_instance_valid(anim):return false
 actor=model;animation=anim
 for name in JOINT_NAMES:
  var n:=model.find_child(name,true,false) as Node3D
  if not is_instance_valid(n):return false
  joints[name]=n;rest[name]=n.transform
 if not set_mobile(mobile):return false
 return true
func set_mobile(mobile:bool)->bool:
 if is_instance_valid(armor) and mobile_profile==mobile:return true
 var path:="res://assets/characters/foldframe_armor_mobile.glb" if mobile else "res://assets/characters/foldframe_armor.glb"
 if not ResourceLoader.exists(path):return false
 var pack:=load(path) as PackedScene
 if pack==null:return false
 var next:=pack.instantiate() as Node3D
 if not is_instance_valid(next):return false
 var targets:Dictionary={}
 for name in MODULE_NAMES:
  var module:=next.find_child(name,true,false) as Node3D
  if not is_instance_valid(module):next.free();return false
  targets[name]=module
 # Keep armor outside the base hero rig so its extra mesh paths never
 # invalidate the original mobile/full material asset switch.
 if is_instance_valid(armor):
  armor.get_parent().remove_child(armor);armor.queue_free()
 armor=next;actor.get_parent().add_child(armor)
 modules=targets;mobile_profile=mobile
 _armor_pose(last_mix)
 return true
func _armor_pose(mix:float)->void:
 last_mix=mix
 for name in modules:
  var left:bool=str(name).ends_with("_L")
  var side:float=-1.0 if left else 1.0
  var normal_pos:=Vector3.ZERO;var folded_pos:=Vector3.ZERO
  var normal_rot:=Vector3.ZERO;var folded_rot:=Vector3.ZERO
  if str(name).begins_with("Vane"):
   normal_pos=Vector3(side*.168,1.19,.27);normal_rot.z=side*-.10
   folded_pos=Vector3(side*.292,.64,.095);folded_rot=Vector3(.10,side*PI*.5,side*.04)
  elif str(name).begins_with("Rail"):
   normal_pos=Vector3(side*.064,1.01,.30)
   folded_pos=Vector3(side*.183,.47,.20);folded_rot=Vector3(.20,side*.66,side*.13)
  else:
   normal_pos=Vector3(side*.064,1.405,.205)
   folded_pos=Vector3(side*.178,.82,-.13);folded_rot=Vector3(.10,side*PI*.5,side*.12)
  var ease:=smoothstep(0.0,1.0,mix)
  modules[name].position=normal_pos.lerp(folded_pos,ease)
  modules[name].rotation=normal_rot.lerp(folded_rot,ease)

func goal(name:String,walk:float)->Transform3D:
 var t:Transform3D=rest[name]
 var p:=t.origin;var r:=Vector3.ZERO
 var side:float=-1.0 if name.ends_with("_L") else 1.0
 match name:
  "heroRig":p.y=-.36
  "Head":p=Vector3(0,1.03,-.21);r.x=-.10
  "Torso":p.y=.71;p.z=.10;r.x=deg_to_rad(-35)
  "Leg_L","Leg_R":r.x=deg_to_rad(60+side*walk)
  "Shin_L","Shin_R":r.x=deg_to_rad(-120-side*walk*.80)
  "Foot_L","Foot_R":r.x=deg_to_rad(60-side*walk*.20)
  "Arm_L","Arm_R":p.x*=.80;r.x=deg_to_rad(-28);r.z=deg_to_rad(-side*24)
  "Forearm_L","Forearm_R":r.x=deg_to_rad(105);r.z=deg_to_rad(-side*14)
  "Hand_L","Hand_R":r.x=deg_to_rad(-15)
 return Transform3D(Basis.from_euler(r),p)
func apply(mix:float,dt:float,moving:bool)->bool:
 if joints.size()!=JOINT_NAMES.size():return false
 _armor_pose(mix)
 if mix<=.001:
  if active:
   for name in joints:joints[name].transform=rest[name]
   active=false;animation.active=true
  return false
 if not active:
  animation.active=false;active=true
 phase+=dt*(6.5 if moving else 0.0)
 var walking:=sin(phase)*7.5 if moving else 0.0
 for name in joints:
  var t:Transform3D=rest[name]
  joints[name].transform=t.interpolate_with(goal(name,walking),smoothstep(0.0,1.0,mix))
 # Correct visual-only foot support using just the two rigid shoe meshes,
 # never moving the actual CharacterBody or changing collision.
 var foot_y:=INF
 for side in ["Foot_L","Foot_R"]:
  for n:MeshInstance3D in joints[side].find_children("*","MeshInstance3D",true,false):
   if n.mesh==null:continue
   var box:AABB=actor.global_transform.affine_inverse()*n.global_transform*n.mesh.get_aabb()
   foot_y=minf(foot_y,box.position.y)
 if is_finite(foot_y):joints["heroRig"].position.y-=foot_y
 return true
func bounds_in_actor()->AABB:
 var out:=AABB();var first:=true
 var meshes:=actor.find_children("*","MeshInstance3D",true,false)
 if is_instance_valid(armor):meshes.append_array(armor.find_children("*","MeshInstance3D",true,false))
 for n:MeshInstance3D in meshes:
  if n.mesh==null:continue
  var relative:=actor.global_transform.affine_inverse()*n.global_transform
  var box:AABB=relative*n.mesh.get_aabb()
  if first:out=box;first=false
  else:out=out.merge(box)
 return out
