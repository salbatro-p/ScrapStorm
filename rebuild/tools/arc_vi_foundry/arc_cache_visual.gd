extends Node3D
const Fx=preload("res://gameplay/signal_vfx.gd")
var fx:Node3D;var camera:Camera3D;var profile:="performance"
const ORIGIN=Vector3(0,1.45,1.5)
const ENDS:=[Vector3(-4,1.65,-4),Vector3(0,3.5,-6),Vector3(4,1.4,-7),Vector3(-2,1.7,-11)]
func _ready()->void:
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#091322");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#91a6ba");env.environment.ambient_light_energy=.65;add_child(env)
 camera=Camera3D.new();camera.position=Vector3(0,4.4,9.6);add_child(camera);camera.look_at(Vector3(0,1.2,-4));camera.fov=55;camera.current=true
 var floor:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=Vector3(28,.1,34);floor.mesh=mesh;floor.position=Vector3(0,-.06,-5);var material:=StandardMaterial3D.new();material.albedo_color=Color("#29394a");floor.material_override=material;add_child(floor)
 for target:Vector3 in ENDS:
  var t:=MeshInstance3D.new();var s:=SphereMesh.new();s.radius=.17;s.height=.34;t.mesh=s;t.position=target;var m:=StandardMaterial3D.new();m.albedo_color=Color("#6dd3bf");m.emission_enabled=true;m.emission=Color("#6dd3bf");t.material_override=m;add_child(t)
 var origin:=MeshInstance3D.new();var o:=SphereMesh.new();o.radius=.14;o.height=.28;origin.mesh=o;origin.position=ORIGIN;var m:=StandardMaterial3D.new();m.albedo_color=Color("#f1b95d");m.emission_enabled=true;m.emission=Color("#f1b95d");origin.material_override=m;add_child(origin)
 fx=Fx.new();fx.profile=profile;add_child(fx);fx.set_process(false);draw_arc(0)
 print("ARC_VISUAL_BOOT")
func draw_arc(i:int)->void:
 fx._process(1.0)
 for k in ENDS.size():fx.arc(ORIGIN,ENDS[k],Color("#ffd58a") if k%2==0 else Color("#87dcf7"))
 print("ARC_VISUAL_SHOT ",i," ",profile)
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo:return
 var code:int=e.physical_keycode
 if code>=KEY_F1 and code<=KEY_F6:draw_arc(code-KEY_F1)
 elif code==KEY_F10:
  profile="quality" if profile=="performance" else "performance";fx.profile=profile;print("ARC_VISUAL_PROFILE ",profile)
