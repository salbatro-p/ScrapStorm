extends Node3D
const Enemy=preload("res://gameplay/enemy.gd")
class Target extends CharacterBody3D:
 var damage:=0.
 var active:=true
 func take_damage(amount:float,_source:Vector3)->void:damage+=amount
var enemy:ScrapEnemy
var hero:Target
var stage:=0
var busy:=false
var ticks:=0
var clock_steps:=[0,60,120,240,360]
var trail:Node3D
var label:Label
func material(c:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.82;return m
func box(at:Vector3,size:Vector3,c:Color)->void:
 var b:=StaticBody3D.new();b.position=at;b.collision_layer=1;b.collision_mask=2|4;add_child(b)
 var sh:=CollisionShape3D.new();var bs:=BoxShape3D.new();bs.size=size;sh.shape=bs;b.add_child(sh)
 var mesh:=MeshInstance3D.new();var bm:=BoxMesh.new();bm.size=size;mesh.mesh=bm;mesh.material_override=material(c);b.add_child(mesh)
func _ready()->void:
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#111c2c");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d3e4f7");env.environment.ambient_light_energy=.85;add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-62,-40,0);sun.light_energy=1.1;sun.shadow_enabled=true;add_child(sun)
 box(Vector3(0,-.5,0),Vector3(32,1,32),Color("#33455a"))
 box(Vector3(0,3,-2),Vector3(.4,6,6),Color("#506270"))
 box(Vector3(2,3,0),Vector3(4,6,.4),Color("#506270"))
 hero=Target.new();hero.position=Vector3(-5,.015,5);hero.collision_layer=2;hero.collision_mask=1|4;add_child(hero);hero.set_meta("graphics_preset","performance")
 var shape:=CollisionShape3D.new();var cap:=CapsuleShape3D.new();cap.radius=.36;cap.height=1.8;shape.shape=cap;shape.position.y=.9;hero.add_child(shape)
 var model=load("res://assets/characters/hero.glb").instantiate();hero.add_child(model)
 var marker:=MeshInstance3D.new();var disc:=CylinderMesh.new();disc.top_radius=.85;disc.bottom_radius=.85;disc.height=.025;marker.mesh=disc;marker.material_override=material(Color("#60c4ee"));marker.position.y=.03;hero.add_child(marker)
 enemy=Enemy.new();enemy.position=Vector3(.75,.015,-.75);enemy.configure("patrol",hero,1.0);add_child(enemy);enemy._orbit_sign=1.0;enemy.set_physics_process(false)
 var cam:=Camera3D.new();cam.position=Vector3(0,28,0);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=16;add_child(cam);cam.look_at(Vector3(0,0,0),Vector3.FORWARD);cam.make_current()
 trail=Node3D.new();add_child(trail)
 var layer:=CanvasLayer.new();add_child(layer);label=Label.new();label.position=Vector2(20,20);label.add_theme_font_size_override("font_size",22);label.text="SCRAPSTORM | AI collision fixture";layer.add_child(label)
 print("CORNER_VISUAL_BOOT")
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.physical_keycode==KEY_F1 and e.pressed and not e.echo and not busy and stage<clock_steps.size():
  busy=true;sample()
func sample()->void:
 var target_ticks:int=clock_steps[stage]
 enemy.set_physics_process(true)
 while ticks<target_ticks:
  await get_tree().physics_frame;ticks+=1
  if ticks%12==0:
   var m:=MeshInstance3D.new();var mesh:=SphereMesh.new();mesh.radius=.10;mesh.height=.20;m.mesh=mesh;m.material_override=material(Color("#ffbb66"));trail.add_child(m);m.position=enemy.global_position+Vector3.UP*.14
 enemy.set_physics_process(false)
 var los:=enemy._line_of_sight(hero.global_position)
 label.text="SCRAPSTORM | AI collision fixture\n%.1f s  |  LOS: %s  |  damage: %.1f"%[ticks/60.0,"CLEAR" if los else "BLOCKED",hero.damage]
 for i in 4:await RenderingServer.frame_post_draw
 print("CORNER_VISUAL_FRAME ",JSON.stringify({"id":stage,"ticks":ticks,"enemy":str(enemy.global_position),"los":los,"damage":hero.damage,"state":enemy.state}))
 stage+=1;busy=false
