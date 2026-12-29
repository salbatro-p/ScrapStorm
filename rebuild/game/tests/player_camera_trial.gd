extends "res://gameplay/player.gd"
## Experimental exact-write elimination; actual spring collision still checked
## on every invocation, including while the view target remains static.
func _camera_geometry()->void:
 if camera==null:return
 var length:=3.65*camera_blend
 if not is_equal_approx(spring.spring_length,length):spring.spring_length=length
 var stance:float=float(foldframe.visual_mix) if foldframe!=null else 0.0
 var pivot:=Vector3(0,lerpf(1.62,.87,stance),0).lerp(Vector3(lerpf(.38,.18,stance),lerpf(1.72,.94,stance),0),camera_blend)
 if camera_pivot.position!=pivot:camera_pivot.position=pivot
 var fov:=lerpf(78.0,68.0,camera_blend)
 if camera.fov!=fov:camera.fov=fov
 _camera_model_visibility()
 var cam_y:=lerpf(.045,0.0,smoothstep(0.0,.30,camera_blend))
 if not is_equal_approx(camera.position.y,cam_y):camera.position.y=cam_y
