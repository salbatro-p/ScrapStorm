extends Node3D
const Enemy=preload("res://gameplay/enemy.gd")
class Target extends CharacterBody3D:
 var damage:=0.
 var active:=true
 func take_damage(amount:float,_source:Vector3)->void:damage+=amount
var enemy:ScrapEnemy
var hero:Target
var cam:Camera3D
var stage:=0
var busy:=false
var ticks:=0
var steps:=[105,120,132,144,156,180]
var label:Label
func material(c:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.82;return m
func box(at:Vector3,size:Vector3,c:Color,collide:bool=false)->void:
 var mesh:=MeshInstance3D.new();var bm:=BoxMesh.new();bm.size=size;mesh.mesh=bm;mesh.material_override=material(c);mesh.position=at;add_child(mesh)
 if collide:
  var b:=StaticBody3D.new();b.position=at;b.collision_layer=1;b.collision_mask=2|4;add_child(b)
  var sh:=CollisionShape3D.new();var bs:=BoxShape3D.new();bs.size=size;sh.shape=bs;b.add_child(sh)
func _ready()->void:
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#101e2c");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#e5edf8");env.environment.ambient_light_energy=.85;add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48,-43,0);sun.light_energy=1.4;sun.shadow_enabled=true;add_child(sun)
 var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-25,125,0);fill.light_energy=.65;add_child(fill)
 box(Vector3(0,-.5,0),Vector3(18,1,48),Color("#334559"),true)
 for i in range(-22,22):box(Vector3(0,.003,float(i)),Vector3(5,.006,.025),Color("#8194aa"))
 hero=Target.new();hero.position=Vector3(0,.015,-15);hero.collision_layer=2;hero.collision_mask=1|4;add_child(hero);hero.set_meta("graphics_preset","quality")
 var shape:=CollisionShape3D.new();var cap:=CapsuleShape3D.new();cap.radius=.36;cap.height=1.8;shape.shape=cap;shape.position.y=.9;hero.add_child(shape)
 enemy=Enemy.new();enemy.position=Vector3(0,.015,6);enemy.configure("erased",hero,1.0);add_child(enemy);enemy.set_physics_process(false);enemy._animation.active=false
 cam=Camera3D.new();cam.fov=35;add_child(cam);cam.make_current()
 var layer:=CanvasLayer.new();add_child(layer);label=Label.new();label.position=Vector2(20,20);label.add_theme_font_size_override("font_size",22);layer.add_child(label)
 print("RUN_VISUAL_BOOT")
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.physical_keycode==KEY_F1 and e.pressed and not e.echo and not busy and stage<steps.size():busy=true;sample()
func sample()->void:
 enemy.set_physics_process(true);enemy._animation.active=true
 while ticks<steps[stage]:
  await get_tree().physics_frame;ticks+=1
 enemy.set_physics_process(false);enemy._animation.active=false
 cam.global_position=enemy.global_position+Vector3(4.,1.65,-1.7);cam.look_at(enemy.global_position+Vector3(0,.95,0))
 var clip:=String(enemy._animation_clip);var rate:=enemy._animation.speed_scale
 label.text="ERASED | Actual forward pursuit  %.2f s\n%s | rate %.2f | engine position %.2f"%( [ticks/60.,clip,rate,enemy.global_position.z])
 for i in 4:await RenderingServer.frame_post_draw
 print("RUN_VISUAL_FRAME ",JSON.stringify({"id":stage,"ticks":ticks,"clip":clip,"rate":rate,"pos":str(enemy.global_position),"body_speed":enemy._horizontal(enemy.get_real_velocity()).length()}))
 stage+=1;busy=false
