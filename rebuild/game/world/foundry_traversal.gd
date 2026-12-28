extends RefCounted
## Ordered physical crossing witness. No progress from proximity alone,
## teleporting past a duct, standing, or approaching its far side first.
const Design=preload("res://world/iteration_foundry_design.gd")
var next_id:=0
var near_seen:=false
var entered:=false
var previous:=Vector3(INF,INF,INF)
func sample(player:CharacterBody3D)->int:
 if not is_instance_valid(player) or next_id>=Design.DOCKS.size():return -1
 var p:Vector3=player.global_position
 var row:Dictionary=Design.DOCKS[next_id]
 var x:float=row.x;var z:float=row.z
 var old:=previous;previous=p
 # A discontinuous position or loss of physical support cannot verify.
 if old.is_finite() and old.distance_to(p)>1.0:
  near_seen=false;entered=false;return -1
 if not player.is_on_floor():
  entered=false;return -1
 var fold:Variant=player.get("foldframe")
 var compact:bool=fold!=null and fold.compact()
 var centered:=absf(p.x-x)<Design.OPENING_WIDTH*.5-.38
 if p.z>=z+2.05:
  if centered:near_seen=true
  entered=false
 if p.z>z-1.4 and p.z<z+1.4:
  if near_seen and compact and centered:entered=true
  else:entered=false
 if p.z<=z-2.05 and p.z>z-4.2 and entered and compact and centered:
  var result:=next_id;next_id+=1;near_seen=false;entered=false;return result
 if p.z<z-4.2 and not entered:near_seen=false
 return -1
