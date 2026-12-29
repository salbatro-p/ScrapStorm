extends RefCounted
## Fictional salvage suit modules. Stable save/input IDs remain in Main; this
## module owns deterministic, camera-relative selection rather than spell AoE.
const JAM_RANGE:=18.0
const JAM_DOT:=0.57
const JAM_LIMIT:=3
const CASCADE_RANGE:=7.0
const CASCADE_DAMAGE:=[85.0,48.0,26.0]

static func flat_direction(v:Vector3)->Vector3:
 var p:=Vector3(v.x,0,v.z)
 return p.normalized() if p.length_squared()>.000001 else Vector3.FORWARD

static func bearing(origin:Vector3,at:Vector3,camera_basis:Basis)->float:
 var front:=flat_direction(-camera_basis.z)
 var right:=front.cross(Vector3.UP).normalized()
 var offset:=at-origin;offset.y=0.0
 if offset.length_squared()<.000001:return 0.0
 return atan2(offset.dot(right),offset.dot(front))

static func jam_candidates(records:Array,origin:Vector3,forward:Vector3)->Array:
 var facing:=flat_direction(forward)
 var ranked:Array=[]
 for record in records:
  if not bool(record.get("visible",false)):continue
  var offset:Vector3=record.at-origin
  var horizontal:=Vector3(offset.x,0,offset.z)
  if horizontal.length_squared()<.000001 or offset.length()>JAM_RANGE:continue
  var dot:=horizontal.normalized().dot(facing)
  if dot<JAM_DOT:continue
  ranked.append({"record":record,"score":dot-distance_penalty(offset.length()),"id":int(record.id)})
 ranked.sort_custom(func(a,b):return a.id<b.id if is_equal_approx(a.score,b.score) else a.score>b.score)
 var result:Array=[]
 for i in mini(JAM_LIMIT,ranked.size()):result.append(ranked[i].record)
 return result

static func distance_penalty(distance:float)->float:
 return distance*.013

static func cascade_next(records:Array,from:Vector3,visited:Dictionary)->Dictionary:
 var best:Dictionary={};var best_dist:=INF
 for record in records:
  if not bool(record.get("visible",false)) or visited.has(int(record.id)):continue
  var distance:=from.distance_to(record.at)
  if distance>CASCADE_RANGE:continue
  if distance<best_dist-.0001 or (is_equal_approx(distance,best_dist) and (best.is_empty() or int(record.id)<int(best.id))):
   best=record;best_dist=distance
 return best

## Original shield presentation: eight open-top directional plates, one mesh,
## no spherical shell covering the sights. Physics protection stays unchanged.
static func deflector_mesh()->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for panel in 8:
  var a:=TAU*float(panel)/8.0+.08;var b:=TAU*float(panel+1)/8.0-.08
  var p0:=Vector3(sin(a)*1.22,-.58,cos(a)*1.22)
  var p1:=Vector3(sin(b)*1.22,-.58,cos(b)*1.22)
  var p2:=Vector3(sin(b)*1.13,.78,cos(b)*1.13)
  var p3:=Vector3(sin(a)*1.13,.78,cos(a)*1.13)
  var normal:=Vector3(sin((a+b)*.5),0,cos((a+b)*.5))
  # Each panel owns local UV; vertical strips are consistent between panels.
  for pair in [[p0,Vector2(0,1)],[p1,Vector2(1,1)],[p2,Vector2(1,0)],[p0,Vector2(0,1)],[p2,Vector2(1,0)],[p3,Vector2(0,0)]]:
   st.set_normal(normal);st.set_uv(pair[1]);st.add_vertex(pair[0])
 return st.commit()
