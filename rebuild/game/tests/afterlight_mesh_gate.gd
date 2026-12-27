extends SceneTree
const Design=preload("res://world/afterlight_design.gd")
func _initialize()->void:
 var failed:=0
 for type in range(3):
  var m:Mesh=Design._rough_rock(type)
  var a:Array=m.surface_get_arrays(0)
  var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
  var sides:=0;var inward:=0;var outward:=0
  for i in range(0,390,3):
   var p:Vector3=(v[i]+v[i+1]+v[i+2])/3.0
   var h:=Vector3(p.x,0,p.z).normalized()
   var face:Vector3=(n[i]+n[i+1]+n[i+2])/3.0
   if face.dot(h)>0.0:outward+=1
   else:inward+=1
   sides+=1
  if inward>0:failed+=1
  print("ROCK NORMALS ",type," outward ",outward," inward ",inward)
 var m:Mesh=Design._fractured_crystal()
 var a:Array=m.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var good:=0;var bad:=0
 for i in range(0,v.size(),3):
  var p:Vector3=(v[i]+v[i+1]+v[i+2])/3.0
  var h:=Vector3(p.x,0,p.z).normalized()
  if n[i].dot(h)>0:good+=1
  else:bad+=1
 print("CRYSTAL normals outward ",good," inward ",bad)
 if bad>0:failed+=1
 quit(failed)
