extends Node3D
const BASE=preload("res://assets/characters/v89_baseline.glb")
const NEW=preload("res://assets/characters/hero.glb")
var actors:Array[Node3D]=[]
var players:Array[AnimationPlayer]=[]
var cam:Camera3D
var underlays:Array[MeshInstance3D]=[]
var meshes:Array[MeshInstance3D]=[]
func walk(n:Node):
 if n is AnimationPlayer: players.append(n)
 if n is MeshInstance3D:
  meshes.append(n)
  if n.skin!=null:underlays.append(n)
 for c in n.get_children():walk(c)
func capture(name:String):
 await RenderingServer.frame_post_draw
 var image=get_viewport().get_texture().get_image()
 var b64=Marshalls.raw_to_base64(image.save_png_to_buffer())
 for i in range(ceili(float(b64.length())/18000.0)):
  print("LAMP_PNG ",name," ",i," ",b64.substr(i*18000,18000))
 print("LAMP_CAPTURE ",name," ",image.get_width(),"x",image.get_height())
func pose(clip:String,time:float):
 for a in players:
  a.play(clip);a.seek(time,true);a.advance(0);a.pause()
 for i in range(3):await get_tree().process_frame
func camera_at(y:float,z:float,sz:float):
 cam.position=Vector3(0,y,z)
 cam.look_at(Vector3(0,y,0))
 cam.size=sz
func lining_only(v:bool):
 for m in meshes:m.visible=(not v or m in underlays)
func _ready():
 var world=WorldEnvironment.new();var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#26303b");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#b9d1ea");env.ambient_light_energy=.7;world.environment=env;add_child(world)
 for spec in [[Vector3(-3,4,3),Color("#ffdec4"),1.5],[Vector3(2,3,-3),Color("#98bafc"),1.0]]:
  var l=DirectionalLight3D.new();add_child(l);l.position=spec[0];l.look_at(Vector3(0,1,0));l.light_color=spec[1];l.light_energy=spec[2]
 cam=Camera3D.new();add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.current=true
 for i in range(2):
  var a=(BASE if i==0 else NEW).instantiate() as Node3D
  add_child(a);a.position.x=(-.7 if i==0 else .7);actors.append(a);walk(a)
 camera_at(.95,-4,2.25)
 await pose("Idle",0.5);await capture("full_idle")
 await pose("StrideRun",.27);await capture("full_stride")
 await pose("Stagger",.36666667);await capture("full_stagger")
 lining_only(true);await capture("lining_stagger")
 await pose("Death",1.39999);await capture("lining_death")
 camera_at(1.55,-4,1.08);actors[0].position.x=-.36;actors[1].position.x=.36
 await pose("Stagger",.36666667);await capture("lining_neck_close")
 camera_at(1.55,4,1.08);await capture("lining_neck_rear")
 print("LAMP_VISUAL_DONE 7")
