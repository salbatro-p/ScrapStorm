extends RefCounted
## Zez is a noncombat scout. Decisions happen at 5 Hz; flight uses swept
## environment collision each physics tick. No quest/reward mutation.
const SPEED:=6.4
const RADIUS:=.38
var actor:Node3D
var player:Node3D
var state:="escort"
var velocity:=Vector3.ZERO
var goal:=Vector3.ZERO
var _shape:=SphereShape3D.new()
var _sample_time:=0.0
var _still:=0.0
var _previous:=Vector3.ZERO
var _cooldown:=0.0
var _cue:=""
var _seen_markers:Dictionary={}
var _threat_seen:=false
var _look_target:=Vector3.ZERO
var _anim:AnimationPlayer
var _moving:=false
var decisions:=0
func bind(n:Node3D,p:Node3D)->void:
 actor=n;player=p;_shape.radius=RADIUS;goal=n.global_position;_previous=p.global_position
 var ap:=n.find_children("*","AnimationPlayer",true,false)
 if not ap.is_empty():
  _anim=ap[0]
  if _anim.has_animation("Idle"):_anim.play("Idle")
 _look_target=p.global_position
func _space()->PhysicsDirectSpaceState3D:
 return actor.get_world_3d().direct_space_state
func _query(pos:Vector3)->PhysicsShapeQueryParameters3D:
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=_shape;q.transform=Transform3D(Basis.IDENTITY,pos);q.collision_mask=1
 q.collide_with_areas=false;q.margin=.04
 return q
func clear_at(pos:Vector3)->bool:
 return _space().intersect_shape(_query(pos),1).is_empty()
func _fraction(from:Vector3,to:Vector3)->float:
 if from.distance_squared_to(to)<.000001:return 1.0
 var q:=_query(from);q.motion=to-from
 var result:=_space().cast_motion(q)
 return result[0] if not result.is_empty() else 0.0
func _visible(from:Vector3,to:Vector3)->bool:
 var q:=PhysicsRayQueryParameters3D.create(from,to,1);q.collide_with_areas=false
 return _space().intersect_ray(q).is_empty()
func _choose(markers:Array,enemies:Array,allow_cue:bool)->void:
 decisions+=1
 var p:=player.global_position
 var origin:=actor.global_position
 var facing:=player.global_transform.basis
 var danger:Node3D=null
 var nearest:=8.0
 for e in enemies:
  if not is_instance_valid(e) or not e is Node3D or e.is_queued_for_deletion():continue
  if e.get("health")!=null and float(e.get("health"))<=0.0:continue
  var ep:Vector3=e.global_position+Vector3.UP*.8
  var d:=p.distance_to(ep)
  if d<nearest and _visible(origin,ep):
   danger=e;nearest=d
 var terminal:Node3D=null
 var dist:=6.0
 if _still>3.0 and danger==null:
  for m in markers:
   if not is_instance_valid(m) or m.is_queued_for_deletion() or m.has_meta("boss_marker") or m.has_meta("field_record_id") or m.has_meta("echo_id"):continue
   if m.get("completed")==true:continue
   var target:Vector3=m.global_position+Vector3.UP*.48
   var d:=p.distance_to(target)
   if d<dist and _visible(origin,target) and _visible(p+Vector3.UP*.85,target):terminal=m;dist=d
 var desired:=p+facing*Vector3(2.0,1.75,.9)
 state="regroup" if origin.distance_to(p)>6.0 else "escort"
 _look_target=p+Vector3.UP*.9
 if danger!=null:
  state="evade"
  var away:=p-danger.global_position;away.y=0
  desired=p+away.normalized()*2.4+Vector3.UP*1.9
  _look_target=danger.global_position+Vector3.UP*.8
  if allow_cue and not _threat_seen and _cooldown<=0.0:_cue="threat"
  _threat_seen=true
 else:
  _threat_seen=false
  if terminal!=null:
   state="scan";_look_target=terminal.global_position+Vector3.UP*.48
   desired=p+facing*Vector3(1.65,1.9,1.4)
   var key:=terminal.get_instance_id()
   if allow_cue and not _seen_markers.has(key) and _cooldown<=0.0:
    _cue="terminal";_seen_markers[key]=true
 # Evaluate a tightly bounded set of alternate flight slots. In blocked
 # rooms hold position rather than jump through geometry to the player.
 var candidates:Array[Vector3]=[desired,p+facing*Vector3(-2.0,1.75,.9),p+facing*Vector3(1.8,2.35,1.2),p+facing*Vector3(-1.8,2.35,1.2),p+Vector3.UP*2.6]
 var best:Vector3=origin
 var score:=INF
 for v in candidates:
  if not clear_at(v) or _fraction(origin,v)<.995:continue
  var cost:=v.distance_to(desired)+origin.distance_to(v)*.15
  if cost<score:score=cost;best=v
 if best==origin and origin.distance_to(p)>3.0:
  # Local detour around an obstruction, never a straight-through teleport.
  for offset:Vector3 in [Vector3(1.35,0,0),Vector3(-1.35,0,0),Vector3(0,0,1.35),Vector3(0,0,-1.35),Vector3(0,1.2,0)]:
   var v:=origin+offset
   if not clear_at(v) or _fraction(origin,v)<.995:continue
   var cost:=v.distance_to(desired)
   if cost<origin.distance_to(desired)+.35 and cost<score:score=cost;best=v
 if best==origin:state="hold"
 goal=best
func tick(dt:float,markers:Array,enemies:Array,allow_cue:bool=true)->void:
 if not is_instance_valid(actor) or not is_instance_valid(player):return
 _cooldown=maxf(0,_cooldown-dt)
 _still=_still+dt if _previous.distance_to(player.global_position)<.016 else 0.0
 _previous=player.global_position
 _sample_time-=dt
 if _sample_time<=0.0:
  _sample_time=.2;_choose(markers,enemies,allow_cue)
 var from:=actor.global_position
 var delta:=goal-from
 var desired:=delta.limit_length(SPEED*dt)/maxf(dt,.001)
 velocity=velocity.move_toward(desired,14*dt)
 var motion:=velocity*dt
 var fraction:=_fraction(from,from+motion)
 if fraction<.999:velocity=Vector3.ZERO
 if clear_at(from+motion*maxf(0,fraction-.015)):
  actor.global_position=from+motion*maxf(0,fraction-.015)
 var direction:=_look_target-actor.global_position
 if direction.length_squared()>.01:
  actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-direction.x,-direction.z),minf(1.0,dt*5.0))
 var moving:=velocity.length()>.45
 if moving!=_moving:
  _moving=moving
  if is_instance_valid(_anim):
   var clip:="Walk" if moving else "Idle"
   if _anim.has_animation(clip):_anim.play(clip,.16)
func consume_cue()->String:
 var cue:=_cue;_cue=""
 if not cue.is_empty():_cooldown=26.0
 return cue
