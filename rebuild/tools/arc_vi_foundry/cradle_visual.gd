extends Node3D
var camera:Camera3D;var model:Node3D;var profile:="performance";var view_index:=0
const VIEWS:=[Vector3(6,3.3,7.4),Vector3(.1,2.9,8.4),Vector3(-6,3.2,5.4),Vector3(5.8,4.6,-5.8),Vector3(0,6.6,4.8),Vector3(2.7,2.65,4.5)]
func load_model()->void:
 if is_instance_valid(model):remove_child(model);model.queue_free()
 var file:="res://assets/environment/models/iteration_cradle_mobile.glb" if profile=="performance" else "res://assets/environment/models/iteration_cradle.glb"
 var packed:=load(file) as PackedScene;model=packed.instantiate() as Node3D;add_child(model)
 var tris:=0;var surfaces:=0;var bounds:=AABB();var first:=true
 for part in model.find_children("*","MeshInstance3D",true,false):
  var m:Mesh=part.mesh;surfaces+=m.get_surface_count()
  for i in m.get_surface_count():
   var a:Array=m.surface_get_arrays(i);var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array();tris+=(idx.size() if idx.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3
  var b:AABB=part.global_transform*m.get_aabb();bounds=b if first else bounds.merge(b);first=false
 print("CRADLE_MODEL ",profile," tris ",tris," surfaces ",surfaces," bounds ",bounds)
func _ready()->void:
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#0c1925");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#a5bfce");env.environment.ambient_light_energy=.46;add_child(env)
 var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-47,-35,0);key.light_color=Color("#ffe4c8");key.light_energy=.90;key.shadow_enabled=true;add_child(key)
 var rim:=DirectionalLight3D.new();rim.rotation_degrees=Vector3(-26,135,0);rim.light_color=Color("#6abece");rim.light_energy=.65;add_child(rim)
 var floor:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(24,.15,24);floor.mesh=box;floor.position.y=-.08;var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#283943");mat.roughness=.76;floor.material_override=mat;add_child(floor)
 camera=Camera3D.new();camera.near=.05;camera.far=80;camera.fov=44;add_child(camera);camera.current=true
 load_model();shot(0);print("CRADLE_VISUAL_BOOT")
func shot(i:int)->void:
 view_index=i;camera.position=VIEWS[i];camera.look_at(Vector3(0,2.15,0),Vector3.UP);print("CRADLE_VISUAL_SHOT ",i," ",profile)
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo:return
 var code:int=e.physical_keycode
 if code>=KEY_F1 and code<=KEY_F6:shot(code-KEY_F1)
 elif code==KEY_F10:profile="quality" if profile=="performance" else "performance";load_model();print("CRADLE_VISUAL_PROFILE ",profile)
