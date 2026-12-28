extends Node3D
## Diagnostic visual proof, actual original rig + stance controller in a
## controlled test stage. Not campaign art, not final Foldframe appearance.
const Player=preload("res://gameplay/player.gd")
var actor
var view:Camera3D
func block(at:Vector3,size:Vector3,color:Color,collide:bool=false)->void:
 var mesh:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=size;mesh.mesh=box
 var mat:=StandardMaterial3D.new();mat.albedo_color=color;mat.metallic=.55;mat.roughness=.6;mesh.material_override=mat;add_child(mesh);mesh.position=at
 if collide:
  var floor:=StaticBody3D.new();floor.position=at;add_child(floor)
  var collider:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;collider.shape=shape;floor.add_child(collider)
func _ready()->void:
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#091722");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#b4d5ed");env.environment.ambient_light_energy=.65;add_child(env)
 var key:=DirectionalLight3D.new();key.light_color=Color("#ffe6ca");key.light_energy=1.3;key.rotation_degrees=Vector3(-48,-32,0);key.shadow_enabled=true;add_child(key)
 var rim:=DirectionalLight3D.new();rim.light_color=Color("#71c8de");rim.light_energy=.65;rim.rotation_degrees=Vector3(-25,155,0);add_child(rim)
 block(Vector3(0,-.20,0),Vector3(10,.40,10),Color("#42525b"),true)
 for i in 7:block(Vector3(-3.0+float(i),.005,-1.2),Vector3(.024,.01,4),Color("#b79963"))
 actor=Player.new();actor.foldframe_unlocked=true;actor.active=true;actor.position=Vector3(0,.05,0);actor.camera_mode="tpp";actor.set_meta("graphics_preset","quality");add_child(actor)
 view=Camera3D.new();add_child(view);view.current=true;view.fov=36;view_at(Vector3(3.3,1.7,3.1))
 actor.foldframe.transition_committed.connect(func(v:bool):print("FOLD_VISUAL_COMMIT ",v))
 print("FOLD_VISUAL_BOOT")
func view_at(at:Vector3)->void:
 view.position=at;view.look_at(Vector3(0,.91,0),Vector3.UP)
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo:return
 match e.physical_keycode:
  KEY_F1:view_at(Vector3(3.3,1.7,3.1))
  KEY_F2:actor.foldframe.request()
  KEY_F3:view_at(Vector3(3.8,1.45,0.1))
  KEY_F4:view_at(Vector3(.1,1.65,-4.0))
