extends RefCounted
## Designated two-person receiver. No character collisions, damage or economy.
var held:=0.0
var complete:=false
func reset()->void:held=0.0;complete=false
func tick(dt:float,enabled:bool,body:CharacterBody3D,projection:RefCounted,a:Vector3,b:Vector3)->bool:
 if complete or not enabled or dt<=0.0 or dt>.10 or not is_finite(dt) or not is_instance_valid(body) or projection==null or a.distance_to(b)<=1.3:return false
 var p:=body.global_position
 var player_here:=body.is_on_floor() and absf(p.y-b.y)<.25 and Vector2(p.x-b.x,p.z-b.z).length()<.65
 if player_here and projection.projection_at(a,.65):held+=dt
 else:held=0.0
 if held>=.85:complete=true;return true
 return false
