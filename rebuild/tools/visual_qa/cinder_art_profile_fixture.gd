extends Node
const World=preload("res://world/world.gd")
var world
var camera:Camera3D
var busy=false
const VIEWS=[
 [Vector3(0,7.0,48.5),Vector3(0,3,-53)],
 [Vector3(-6,2.0,18.9),Vector3(-39,7,-5)],
 [Vector3(0,2.4,-34.0),Vector3(0,7.4,-53)]
]
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func _ready()->void:
 get_viewport().scaling_3d_scale=.65
 get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 world=World.new();world.graphics_profile="performance";add_child(world)
 var report:Dictionary=world.build_sector(8,false,false,false,true)
 camera=Camera3D.new();camera.fov=72;camera.far=160;add_child(camera);camera.make_current()
 print("PROFILE_WORLD ",JSON.stringify(report.build_report))
 select(0)
func percent(rows:Array[float],p:float)->float:
 return rows[clampi(ceili(rows.size()*p)-1,0,rows.size()-1)]
func select(id:int)->void:
 if busy:return
 busy=true
 var quality:=id>=3
 get_viewport().scaling_3d_scale=1.0 if quality else .65
 world.set_graphics_profile("quality" if quality else "performance")
 camera.global_position=VIEWS[id%3][0];camera.look_at(VIEWS[id%3][1],Vector3.UP)
 await frames(10)
 var elapsed:Array[float]=[];var prev:=Time.get_ticks_usec()
 for i in range(34):
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();elapsed.append((now-prev)/1000.0);prev=now
 elapsed.sort()
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"mode":"quality" if quality else "performance","p50_ms":percent(elapsed,.5),"p95_ms":percent(elapsed,.95),"p99_ms":percent(elapsed,.99),"max_ms":elapsed.back(),"over100":elapsed.filter(func(x):return x>100.0).size(),"samples":elapsed.size(),"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),"video_memory":int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_5:select(e.physical_keycode-KEY_0)
