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
# Independent pose layer, not gameplay targeting or cooldown. The visible
# neutral arm is prepared gradually whenever a discharge module is equipped.
var ready_weight:=0.0
var ready_support:=0.0
var ready_kind:="arc"
var start_weight:=0.0
var torso:Node3D
var aim_twist:=0.0
const READY_IDLE:=.68
const READY_MOVE:=.48
const READY_SPRINT:=.32
const CONTACT_STEP:=.46

func bind(actor:Node3D)->bool:
 if not is_instance_valid(actor):return false
 torso=actor.find_child("Torso",true,false) as Node3D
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
 # Instant authoritative hit still occurs in this tick. The live palm
 # starts at an already prepared stance, then the tracked visual follows
 # the short remaining extension. Never force a 76-degree snap from idle.
 elapsed=0.0;duration=float(DURATIONS.get(id,.55))
 if kind in ["arc","plasma"]:
  restore_base()
  start_weight=maxf(weight,CONTACT_STEP)
  weight=start_weight
  _apply(pitch)
 else:start_weight=weight
func restore_base()->void:
 for name in previous_base:
  if name=="__torso" and is_instance_valid(torso):torso.quaternion=previous_base[name]
  elif is_instance_valid(joints.get(name)):joints[name].quaternion=previous_base[name]
 previous_base.clear()
func clear()->void:
 restore_base();duration=0.0;elapsed=0.0;weight=0.0;ready_weight=0.0;ready_support=0.0;aim_twist=0.0
func _target(name:String,pitch:float,id:String)->Vector3:
 var left:bool=str(name).ends_with("_L")
 var support:=id in ["plasma","pulse","shield","meteor","thread","forge","prism","inertia","slow"]
 var p:=clampf(pitch,-.72,.58)
 var lead_angle:=76.0
 var bend:=16.0
 if id=="shield":lead_angle=53.0;bend=34.0
 elif id in ["pulse","forge","meteor"]:lead_angle=62.0;bend=28.0
 elif id in ["thread","prism","inertia","slow"]:lead_angle=74.0;bend=19.0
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
func tick(dt:float,pitch:float,selected:String="arc",moving:bool=false,sprinting:bool=false,allowed:bool=true,aim_offset:float=0.0)->void:
 if not valid():return
 var instant:=selected in ["arc","plasma"]
 var want:=0.0
 if allowed and instant:want=READY_SPRINT if sprinting else (READY_MOVE if moving else READY_IDLE)
 ready_kind=selected
 # Modest additive torso aim offsets preserve foot heading and avoid twisting
 # the entire avatar on the first frame of a side-moving cast.
 var twist_goal:=clampf(aim_offset,-1.65,1.65)*smoothstep(0.,.28,maxf(ready_weight,weight)) if allowed and (instant or active()) else 0.0
 aim_twist=move_toward(aim_twist,twist_goal,dt*6.5)
 # Layer speeds are bounded; support begins raising during the existing
 # 480 ms module transition, not after a discharge has been accepted.
 ready_weight=move_toward(ready_weight,want,dt*(4.8 if want>ready_weight else 3.8))
 var support_target:=want if selected=="plasma" else 0.0
 ready_support=move_toward(ready_support,support_target,dt*4.8)
 elapsed=minf(duration,elapsed+dt)
 var target_weight:=0.0
 if active():
  var attack_envelope:=lerpf(start_weight,1.,smoothstep(0.,.075,elapsed)) if kind in ["arc","plasma"] else smoothstep(0.,.085,elapsed)
  var release_envelope:=1.-smoothstep(duration-.17,duration,elapsed)
  target_weight=minf(attack_envelope,release_envelope)
 weight=move_toward(weight,target_weight,dt*(22.0 if target_weight>weight else 13.0))
 if maxf(weight,ready_weight)<=.001 and ready_support<=.001:return
 _apply(pitch)
func _apply(pitch:float)->void:
 if is_instance_valid(torso):
  previous_base["__torso"]=torso.quaternion
  torso.quaternion=Quaternion(Vector3.UP,aim_twist)*torso.quaternion
 for name in JOINTS:
  var joint:Node3D=joints[name]
  previous_base[name]=joint.quaternion
  var left:bool=str(name).ends_with("_L")
  var prepared:=ready_support if left else ready_weight
  var base:=joint.quaternion
  var ready_target:=Basis.from_euler(_target(name,pitch,"plasma" if left else "arc")).get_rotation_quaternion()
  var staged:=base.slerp(ready_target,prepared)
  var target:=Basis.from_euler(_target(name,pitch,kind)).get_rotation_quaternion()
  joint.quaternion=staged.slerp(target,weight)
func palm(right:bool=true)->Node3D:
 return joints.get("Hand_R" if right else "Hand_L")
