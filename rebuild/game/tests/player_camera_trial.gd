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
 var actual_distance:=spring.get_hit_length()
 var hero_clear:=actual_distance>0.82 or (not active and camera_blend>0.99)
 var hero_visible:=camera_blend>0.32 and hero_clear
 if avatar.visible!=hero_visible:avatar.visible=hero_visible
 var gear_visible:=camera_blend<0.25
 if first_person_gear.visible!=gear_visible:first_person_gear.visible=gear_visible
 var gear_scale:=Vector3.ONE*clampf(1.0-smoothstep(0.0,.25,camera_blend),.05,1.0)
 if first_person_gear.scale!=gear_scale:first_person_gear.scale=gear_scale
 var cam_y:=.045 if camera_blend<.001 else 0.0
 if not is_equal_approx(camera.position.y,cam_y):camera.position.y=cam_y
