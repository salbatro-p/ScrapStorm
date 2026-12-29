extends RefCounted
## Zez local traversal scan: physical clearance + support, not magical guidance.
## Does not move the player, change collision or claim a globally solved route.
const STEP:=3.0
const RECHECK:=.55
const MAX_PROBES:=6
const ANGLES:=[0.,.55,-.55,1.10,-1.10,1.57,-1.57]
var next:=Vector3.ZERO
var mode:="signal"
var elapsed:=0.0
var previous_origin:=Vector3(INF,0,INF)
var previous_goal:=Vector3(INF,0,INF)
var previous_id:=0
var side:=0
var scan_count:=0
var step_queries:=0
var max_scan_queries:=0
var body:=CapsuleShape3D.new()
func _init()->void:
 body.radius=.36;body.height=1.65
func clear()->void:
 next=Vector3.ZERO;mode="signal";elapsed=RECHECK;previous_id=0;previous_origin=Vector3(INF,0,INF);previous_goal=Vector3(INF,0,INF);side=0
func age(dt:float)->void:elapsed+=maxf(0.0,dt)
func _step_safe(space:PhysicsDirectSpaceState3D,origin:Vector3,dir:Vector3,length:float,exclude:Array[RID])->bool:
 step_queries+=1
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=body;q.transform=Transform3D(Basis.IDENTITY,origin+Vector3.UP*.90);q.motion=dir*length;q.collision_mask=1;q.exclude=exclude
 var motion:=space.cast_motion(q)
 if motion.size()!=2 or motion[0]<.985:return false
 # Walkable support both halfway and at the end. No pointing into a gap.
 for fraction in [.5,1.0]:
  var at:Vector3=origin+dir*length*float(fraction)
  var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.42,at-Vector3.UP*.62,1,exclude);ray.collide_with_areas=false
  step_queries+=1
  var hit:=space.intersect_ray(ray)
  if hit.is_empty() or Vector3(hit.normal).y<.68:return false
 return true
func resolve(space:PhysicsDirectSpaceState3D,origin:Vector3,goal:Vector3,target_id:int,exclude:Array[RID])->Vector3:
 var distance:=Vector2(goal.x-origin.x,goal.z-origin.z).length()
 if distance<=1.05:
  mode="signal";next=goal;return next
 if previous_id==target_id and elapsed<RECHECK and previous_origin.distance_to(origin)<1.25 and previous_goal.distance_to(goal)<.75:return next
 elapsed=0.;previous_origin=origin;previous_goal=goal;previous_id=target_id;scan_count+=1;step_queries=0
 var raw:=goal-origin;raw.y=0;var forward:=raw.normalized();var length:=minf(STEP,maxf(.7,distance-.45))
 if _step_safe(space,origin,forward,length,exclude):
  next=goal;mode="signal";side=0;max_scan_queries=maxi(max_scan_queries,step_queries);return next
 # Probe nearby headings, prefer the previous successful flank to avoid
 # left/right flicker. Probe count is fixed and no scene graph is traversed.
 var sign_:float=float(side) if side!=0 else 1.0
 var values:=[.55*sign_,-.55*sign_,1.10*sign_,-1.10*sign_,1.57*sign_]
 for i in mini(MAX_PROBES-1,values.size()):
  var angle:float=values[i];var candidate:=forward.rotated(Vector3.UP,angle)
  if _step_safe(space,origin,candidate,length,exclude):
   next=origin+candidate*length;mode="detour";side=1 if angle>0 else -1;max_scan_queries=maxi(max_scan_queries,step_queries);return next
 next=goal;mode="blocked";max_scan_queries=maxi(max_scan_queries,step_queries);return next
