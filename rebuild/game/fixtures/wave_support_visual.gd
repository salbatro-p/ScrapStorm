extends Node3D
const SignalVFX=preload("res://gameplay/signal_vfx.gd")
var fx:Node3D;var camera:Camera3D
var frame_id:=0
var testing:=false
var forms:=["pulse","magnet","shield","slow","meteor"]
var times:=[0.0,.25,.6,.90]
var frame_intervals:Array[float]=[]
func _ready()->void:
 var env:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#111827");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color.WHITE;e.ambient_light_energy=.4;env.environment=e;add_child(env)
 var floor_mesh:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(24,.2,24);floor_mesh.mesh=box;var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#202b3d");floor_mesh.material_override=mat;add_child(floor_mesh);floor_mesh.position.y=-.12
 fx=SignalVFX.new();fx.profile="performance";add_child(fx);fx.set_process(false)
 camera=Camera3D.new();add_child(camera);camera.current=true;camera.fov=63
 position_camera(0);print("WAVE_DISK_BOOT")
func position_camera(i:int)->void:
 camera.position=Vector3(0,10,9) if i==0 else Vector3(8,4,10)
 camera.look_at(Vector3(0,.05,0))
func _input(e:InputEvent)->void:
 if testing or not e is InputEventKey or not e.pressed or e.echo:return
 if e.physical_keycode==KEY_F1:show_next()
 elif e.physical_keycode==KEY_F2:testing=true;bench(false)
 elif e.physical_keycode==KEY_F3:testing=true;bench(true)
func clear()->void:
 for s in fx.slots:s.duration=0.0;s.node.hide();s.node.mesh=null;s.node.material_override=null
func show_next()->void:
 testing=true
 var index:=frame_id
 var variant:=index%2
 var phase_index:=(index/2 as int)%4
 var form_index:=(index/8 as int)%5
 var camera_index:=(index/40 as int)%2
 clear();position_camera(camera_index)
 fx.profile="performance" if variant==1 else "balanced"
 fx.wave(Vector3.ZERO,6.0,Color("#66e6d7"),forms[form_index],1.0)
 var slot:Dictionary=fx.slots[0];slot.wave.set_shader_parameter("phase",times[phase_index])
 if variant==1:fx._update_wave_support(slot,times[phase_index])
 for i in 2:await RenderingServer.frame_post_draw
 print("WAVE_DISK_FRAME ",JSON.stringify({"index":index,"camera":camera_index,"form":form_index,"phase":phase_index,"disk":variant==1,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"prims":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}))
 frame_id+=1;testing=false
func bench(disk:bool)->void:
 clear();position_camera(1);fx.profile="performance" if disk else "balanced"
 # Six overlapping real production shaders, fixed camera/phase. A rendering
 # microbenchmark; not a phone or a complete gameplay FPS result.
 for i in range(6):
  fx.wave(Vector3((i%3-1)*2.1,.01*float(i),float(i/3)*2-1),8.0,Color("#72d8c7"),forms[i%5],1.0)
  fx.slots[i].wave.set_shader_parameter("phase",.42+float(i)*.05)
  if disk:fx._update_wave_support(fx.slots[i],.42+float(i)*.05)
 for i in 15:await RenderingServer.frame_post_draw
 var samples:Array[float]=[];var prev:=Time.get_ticks_usec()
 for i in 90:
  await RenderingServer.frame_post_draw;var now:=Time.get_ticks_usec();samples.append(float(now-prev)/1000);prev=now
 samples.sort()
 print("WAVE_DISK_BENCH ",JSON.stringify({"disk":disk,"p50_ms":samples[45],"p95_ms":samples[85],"samples":samples,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"prims":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}))
 testing=false
