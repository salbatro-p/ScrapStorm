extends RefCounted
## Isolated Counterpart power prototype. Projection is visual, never another
## physical player. Record/playback samples are verified against real terrain.
signal changed(state_name:String)
signal rejected(reason:String)
const SAMPLE_INTERVAL:=.05
const MAX_SECONDS:=6.0
const MAX_SAMPLES:=121
const COST:=18.0
const MIN_DISTANCE:=1.0
const MAX_HOP:=.90
var actor:CharacterBody3D
var ghost:Node3D
var region:=Rect2(-8,-8,16,16)
var state:="idle"
var points:=PackedVector3Array()
var headings:=PackedFloat32Array()
var elapsed:=0.0
var accumulator:=0.0
var travel:=0.0
var play_time:=0.0
var last_valid:=false
var requested:=false
var probe:=CapsuleShape3D.new()
var shape_query:=PhysicsShapeQueryParameters3D.new()
var ground_query:=PhysicsRayQueryParameters3D.new()
func bind(body:CharacterBody3D,visual:Node3D,bounds:Rect2)->bool:
 if not is_instance_valid(body) or not is_instance_valid(visual):return false
 actor=body;ghost=visual;region=bounds;probe.radius=.38;probe.height=1.75
 shape_query.shape=probe;shape_query.collision_mask=1;shape_query.exclude=[actor.get_rid()];shape_query.collide_with_bodies=true;shape_query.collide_with_areas=false
 ground_query.collision_mask=1;ground_query.exclude=[actor.get_rid()];ground_query.collide_with_areas=false
 ghost.hide();return true
func _inside(p:Vector3)->bool:return p.is_finite() and region.has_point(Vector2(p.x,p.z))
func _query(p:Vector3)->PhysicsShapeQueryParameters3D:
 shape_query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.91);shape_query.motion=Vector3.ZERO;return shape_query
func _valid_point(p:Vector3)->bool:
 if not _inside(p) or not is_instance_valid(actor) or not actor.is_inside_tree():return false
 var space:=actor.get_world_3d().direct_space_state
 ground_query.from=p+Vector3.UP*.22;ground_query.to=p-Vector3.UP*.28
 var support:=space.intersect_ray(ground_query)
 if support.is_empty() or support.normal.y<.65 or absf(p.y-float(support.position.y))>.24:return false
 return space.intersect_shape(_query(p),1).is_empty()
func _swept(from:Vector3,to:Vector3)->bool:
 # Exact stationary points share the same support and clearance query.
 # A nonzero motion (even sub-millimetre) retains both endpoint checks.
 if from==to:return _valid_point(to)
 if not _valid_point(from) or not _valid_point(to):return false
 var d:=to-from
 if d.length_squared()<.000001:return true
 var q:=_query(from);q.motion=d
 var out:=actor.get_world_3d().direct_space_state.cast_motion(q)
 return out.size()>=2 and out[0]>.995
func _change_state(value:String)->void:
 if state==value:return
 state=value;changed.emit(state)
func reset()->void:
 points.clear();headings.clear();elapsed=0;accumulator=0;travel=0;play_time=0;last_valid=false;requested=false
 if is_instance_valid(ghost):ghost.hide()
 _change_state("idle")
func _fail(reason:String)->void:
 reset();rejected.emit(reason)
func request()->void:
 # UI/input callback records intent only; all direct-space queries happen
 # in the fixed physics tick, not on a potentially locked physics server.
 requested=true
func _consume_request()->void:
 if not is_instance_valid(actor):return
 match state:
  "idle":
   if not _inside(actor.global_position):rejected.emit("record_region");return
   if not actor.is_on_floor() or not _valid_point(actor.global_position):rejected.emit("record_ground");return
   points.clear();headings.clear();travel=0.0;elapsed=0.0;accumulator=0.0
   points.append(actor.global_position);headings.append(actor.rotation.y);_change_state("recording")
  "recording":_finish_recording()
  "ready":
   if points.size()<2 or not actor.is_on_floor() or not _valid_point(actor.global_position) or not _valid_point(points[0]):_fail("replay_blocked");return
   if not actor.has_method("pay_energy") or not actor.call("pay_energy",COST):rejected.emit("charge_required");return
   play_time=0.0;last_valid=true;ghost.global_position=points[0];ghost.rotation.y=headings[0];ghost.show();_change_state("playing")
  "playing":reset()
func _finish_recording()->void:
 if points.size()<20 or travel<MIN_DISTANCE:_fail("short_recording");return
 _change_state("ready")
func tick(dt:float,eligible:bool)->void:
 if not eligible:
  requested=false # no queued command crosses pause
  if is_instance_valid(ghost) and ghost.has_method("set_playback_paused"):ghost.call("set_playback_paused",true)
  return
 if is_instance_valid(ghost) and ghost.has_method("set_playback_paused"):ghost.call("set_playback_paused",false)
 if not is_instance_valid(actor) or not is_instance_valid(ghost):reset();return
 if dt<=0 or dt>.1 or not is_finite(dt):
  requested=false
  if state=="recording" or state=="playing":_fail("invalid_timestep")
  return
 if state=="ready" and not _inside(actor.global_position):_fail("record_region")
 if requested:requested=false;_consume_request()
 if state=="recording":
  if not actor.is_on_floor():_fail("record_ground");return
  elapsed+=dt;accumulator+=dt
  if accumulator+1e-6>=SAMPLE_INTERVAL:
   accumulator-=SAMPLE_INTERVAL
   var p:=actor.global_position;var prev:=points[points.size()-1]
   if p.distance_to(prev)>MAX_HOP or not _swept(prev,p):_fail("record_discontinuity");return
   travel+=p.distance_to(prev);points.append(p);headings.append(actor.rotation.y)
  if elapsed>=MAX_SECONDS-.0001 or points.size()>=MAX_SAMPLES:_finish_recording()
 elif state=="playing":
  play_time+=dt
  var max_time:=float(points.size()-1)*SAMPLE_INTERVAL
  if play_time>=max_time:reset();return
  var t:=play_time/SAMPLE_INTERVAL;var i:=clampi(floori(t),0,points.size()-2);var fraction:=t-float(i)
  var p:=points[i].lerp(points[i+1],fraction)
  if not _swept(ghost.global_position,p):_fail("replay_blocked");return
  var speed:float=ghost.global_position.distance_to(p)/dt
  ghost.global_position=p;ghost.rotation.y=lerp_angle(headings[i],headings[i+1],fraction);last_valid=true
  if ghost.has_method("set_motion"):ghost.call("set_motion",speed)
func projection_at(point:Vector3,radius:float)->bool:
 if state!="playing" or not last_valid or not is_instance_valid(ghost):return false
 var p:=ghost.global_position
 return radius>0.0 and absf(p.y-point.y)<.25 and Vector2(p.x-point.x,p.z-point.z).length()<=radius
