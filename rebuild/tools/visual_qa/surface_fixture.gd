extends Node3D
const World=preload("res://world/world.gd")
var world:Node3D
var camera:Camera3D
var stage:=-1
var loading:=false
func _ready()->void:
 camera=Camera3D.new();camera.fov=66;camera.current=true;add_child(camera)
 world=World.new();add_child(world);world.graphics_profile="quality"
 select(0)
func select(next:int)->void:
 if loading:return
 loading=true
 var index:=next/2
 if stage<0 or index!=stage/2:
  world.build_sector(index)
 world.set_graphics_profile("quality")
 world.set_process(false)
 stage=next
 var points:Array[Vector3]=[Vector3(3,0,19),Vector3(-5.3,0,10.2),Vector3(-4.5,0,11.3),Vector3(-4.2,0,7),Vector3(-5.1,0,9.8)]
 var point:Vector3=points[index]
 if next%2==0:
  camera.global_position=Vector3(4.1,3.4,29.0)
  camera.look_at(Vector3(0,1.4,2.0))
 else:
  camera.global_position=point+Vector3(2.0,2.25,3.8)
  camera.look_at(point+Vector3(0,1.75,0))
 for i in range(5):await get_tree().process_frame
 await RenderingServer.frame_post_draw
 print("SURFACE_STAGE ",next," ",JSON.stringify({"sector":index,"camera":[camera.global_position.x,camera.global_position.y,camera.global_position.z],"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}))
 loading=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:
  select(e.physical_keycode-KEY_0)
