extends RefCounted
## Original bevel-cut optical cartridge. Same envelope/orientation as the old
## triangular prism, one opaque surface, no colliders, no per-frame geometry.
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
func tri(a:Vector3,b:Vector3,c:Vector3,tone:Color)->void:
 var normal:Vector3=(c-a).cross(b-a).normalized()
 if normal.is_zero_approx():return
 for p in [a,b,c]:vertices.append(p);normals.append(normal);colors.append(tone)
func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color)->void:
 tri(a,b,c,tone);tri(a,c,d,tone)
func ring(size:Vector3,z:float,scale:float)->Array[Vector3]:
 return [Vector3(-size.x*.5*scale,-size.y*.5*scale,z),Vector3(size.x*.5*scale,-size.y*.5*scale,z),Vector3(0,size.y*.5*scale,z)]
func build(size:Vector3)->ArrayMesh:
 vertices.clear();normals.clear();colors.clear()
 var depth:=size.z*.5
 var bevel:=minf(.07,depth*.24)
 var rings:=[ring(size,-depth,.78),ring(size,-depth+bevel,1.),ring(size,depth-bevel,1.),ring(size,depth,.78)]
 # Colored facets encode shaded ceramic edges and the treated optical centre.
 # Materials for active/quiet colour remain the real gameplay materials.
 for j in 3:
  for i in 3:
   var previous:Array[Vector3]=rings[j];var next:Array[Vector3]=rings[j+1]
   var k:=(i+1)%3
   var tone:=Color(.98,.98,.98,1.) if j!=1 else Color(.78+.09*i,.82+.07*i,.86+.06*i,1.)
   quad(previous[i],next[i],next[k],previous[k],tone)
 # Three visible polished facets around each central optical plane, not a
 # noisy texture or a separate draw call. Centre offset makes them asymmetric.
 for side in [0,3]:
  var end:Array[Vector3]=rings[side]
  var centre:=(end[0]+end[1]+end[2])/3.+Vector3(size.x*.11,size.y*.02,0)
  for i in 3:
   var k:=(i+1)%3
   var tone:=Color(.70,.79,.85,1.) if i==0 else (Color(.94,.98,1.,1.) if i==1 else Color(.81,.89,.94,1.))
   if side==0:tri(end[i],end[k],centre,tone)
   else:tri(end[k],end[i],centre,tone)
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_COLOR]=colors
 var result:=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return result
