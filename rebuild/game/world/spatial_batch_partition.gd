extends RefCounted
## Measured experimental spatial grouping. Only used by Afterlight mobile
## when an explicit QA feature flag is present. Default profile is unchanged.
## The renderer culls exact MultiMesh bounds, not approximate manual clipping.
const CELL_METERS:=32.0
const MIN_INSTANCES:=24
const LARGE_FRACTION:=.75
static func cells(mesh:Mesh,transforms:Array,cell_size:float=CELL_METERS)->Dictionary:
 if mesh==null or transforms.size()<MIN_INSTANCES or cell_size<=0.0:return {}
 var buckets:Dictionary={}
 var aabb:=mesh.get_aabb()
 for i in range(transforms.size()):
  var transform:Transform3D=transforms[i]
  var bounds:AABB=transform*aabb
  var center:=bounds.get_center()
  # Large crossing fixtures remain in one global batch; never split instances.
  var key:="global" if maxf(bounds.size.x,bounds.size.z)>cell_size*LARGE_FRACTION else "%d_%d"%[floori(center.x/cell_size),floori(center.z/cell_size)]
  if not buckets.has(key):buckets[key]=[]
  buckets[key].append(i)
 return buckets if buckets.size()>1 else {}
