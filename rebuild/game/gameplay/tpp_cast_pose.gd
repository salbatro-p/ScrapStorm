extends RefCounted
## Upper-body cast layer for Saqr's actual articulated rigid-node rig.
## Base locomotion stays separate. The prior unmodified pose is restored
## before the AnimationPlayer advances, avoiding cumulative rotation drift.
const JOINTS=["Arm_R","Forearm_R","Hand_R","Arm_L","Forearm_L","Hand_L"]
const DURATIONS={"arc":.38,"plasma":.65,"pulse":.62,"shield":.73,"slow":.64,"meteor":.72,"thread":1.02,"forge":.70,"prism":.52,"inertia":.56}
var joints:Dictionary={}
var previous_base:Dictionary={}
var kind:=""
var serial:=0
var elapsed:=0.0
var duration:=0.0
var weight:=0.0
func bind(actor:Node3D)->bool:
 if not is_instance_valid(actor):return false
 for name in JOINTS:
  var n:=actor.find_child(name,true,false) as Node3D
  if n==null:joints.clear();return false
  joints[name]=n
 return true
func valid()->bool:return joints.size()==JOINTS.size()
func active()->bool:return elapsed<duration
func begin(id:String,pitch:float=0.0)->void:
 if not valid():return
 kind=id;serial+=1
 # Repeated shots start from the current layer weight instead of snapping
 # back to rest. A single layer operates regardless of camera perspective.
 elapsed=0.0;duration=float(DURATIONS.get(id,.55))
 # These two powers are instantaneous gameplay discharges. The contact
 # pose must exist on the same tick as the ray, not 85 ms after the hit.
 # No gameplay windup is added. A short settle and smooth recovery follow.
 if kind in ["arc","plasma"]:
  restore_base()
  weight=maxf(weight,.92)
  _apply(pitch)
func restore_base()->void:
 for name in previous_base:
  if is_instance_valid(joints.get(name)):joints[name].quaternion=previous_base[name]
 previous_base.clear()
func clear()->void:
 restore_base();duration=0.0;elapsed=0.0;weight=0.0
func _target(name:String,pitch:float)->Vector3:
 var left:=name.ends_with("_L")
 var support:=kind in ["plasma","pulse","shield","meteor","thread","forge","prism","inertia","slow"]
 var p:=clampf(pitch,-.72,.58)
 var lead_angle:=76.0
 var bend:=16.0
 if kind=="shield":lead_angle=53.0;bend=34.0
 elif kind in ["pulse","forge","meteor"]:lead_angle=62.0;bend=28.0
 elif kind in ["thread","prism","inertia","slow"]:lead_angle=74.0;bend=19.0
 if left:
  if not support:
   if name=="Arm_L":return Vector3(deg_to_rad(17),.08,.13)
   if name=="Forearm_L":return Vector3(deg_to_rad(12),0,0)
   return Vector3.ZERO
  if name=="Arm_L":return Vector3(deg_to_rad(lead_angle-10.0)+p*.72,.12,.16)
  if name=="Forearm_L":return Vector3(deg_to_rad(bend+10.0),.15,.12)
  return Vector3(0,-.06,.08)
 if name=="Arm_R":return Vector3(deg_to_rad(lead_angle)+p,.0,-.045)
 if name=="Forearm_R":return Vector3(deg_to_rad(bend),0,-.035)
 return Vector3(0,.035,-.04)
func tick(dt:float,pitch:float)->void:
 if not valid():return
 elapsed=minf(duration,elapsed+dt)
 var target_weight:=0.0
 if active():
  var attack_envelope:=lerpf(.92,1.,smoothstep(0.,.035,elapsed)) if kind in ["arc","plasma"] else smoothstep(0.,.085,elapsed)
  var release_envelope:=1.-smoothstep(duration-.17,duration,elapsed)
  target_weight=minf(attack_envelope,release_envelope)
 weight=move_toward(weight,target_weight,dt*(22.0 if target_weight>weight else 13.0))
 if weight<=.001:return
 _apply(pitch)
func _apply(pitch:float)->void:
 for name in JOINTS:
  var joint:Node3D=joints[name]
  previous_base[name]=joint.quaternion
  var target:=Basis.from_euler(_target(name,pitch)).get_rotation_quaternion()
  joint.quaternion=joint.quaternion.slerp(target,weight)
func palm(right:bool=true)->Node3D:
 return joints.get("Hand_R" if right else "Hand_L")
