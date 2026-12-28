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
var steps:=[150,180,195,210,270]
var label:Label
func material(c:Color,trans:bool=false)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.85
 if trans:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 return m
func box(at:Vector3,size:Vector3,c:Color,trans:bool=false)->void:
 var b:=StaticBody3D.new();b.position=at;b.collision_layer=1;b.collision_mask=2|4;add_child(b)
 var sh:=CollisionShape3D.new();var bs:=BoxShape3D.new();bs.size=size;sh.shape=bs;b.add_child(sh)
 var mesh:=MeshInstance3D.new();var bm:=BoxMesh.new();bm.size=size;mesh.mesh=bm;mesh.material_override=material(c,trans);b.add_child(mesh)
func _ready()->void:
 var e:=WorldEnvironment.new();e.environment=Environment.new();e.environment.background_mode=Environment.BG_COLOR;e.environment.background_color=Color("#0a1320");e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.environment.ambient_light_color=Color("#d3e4f7");e.environment.ambient_light_energy=1.;add_child(e)
 var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-55,-45,0);light.light_energy=1.5;light.shadow_enabled=true;add_child(light)
 box(Vector3(0,-.5,0),Vector3(20,1,20),Color("#324155"))
 for x in [-2.,2.]:box(Vector3(x,3,0),Vector3(.4,6,4.4),Color(.36,.55,.7,.12),true)
 for z in [-2.,2.]:box(Vector3(0,3,z),Vector3(4.4,6,.4),Color(.36,.55,.7,.12),true)
 hero=Target.new();hero.position=Vector3(8,.015,0);hero.collision_layer=2;hero.collision_mask=1|4;add_child(hero);hero.set_meta("graphics_preset","quality")
 var shape:=CollisionShape3D.new();var cap:=CapsuleShape3D.new();cap.radius=.36;cap.height=1.8;shape.shape=cap;shape.position.y=.9;hero.add_child(shape)
 enemy=Enemy.new();enemy.position=Vector3(0,.015,0);enemy.configure("erased",hero,1.0);add_child(enemy);enemy._orbit_sign=1.;enemy.set_physics_process(false)
 var cam:=Camera3D.new();cam.position=Vector3(5,2.5,3.8);cam.fov=42;add_child(cam);cam.look_at(Vector3(.65,1.0,0));cam.make_current()
 var layer:=CanvasLayer.new();add_child(layer);label=Label.new();label.position=Vector2(20,20);label.add_theme_font_size_override("font_size",22);label.text="SCRAPSTORM | locomotion diagnostic";layer.add_child(label)
 print("MOTION_VISUAL_BOOT")
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.physical_keycode==KEY_F1 and e.pressed and not e.echo and not busy and stage<steps.size():busy=true;sample()
func sample()->void:
 enemy.set_physics_process(true)
 var target:int=steps[stage]
 while ticks<target:
  await get_tree().physics_frame;ticks+=1
 enemy.set_physics_process(false)
 var clip:=String(enemy._animation_clip)
 var rate:=enemy._animation.speed_scale
 # Freeze clip progression only for screenshot capture; next sample resumes.
 enemy._animation.active=false
 label.text="SCRAPSTORM | locomotion diagnostic\n%.2f s  |  %s  |  rate %.2f  |  LOS blocked"%[ticks/60.,clip,rate]
 for i in 4:await RenderingServer.frame_post_draw
 print("MOTION_VISUAL_FRAME ",JSON.stringify({"id":stage,"ticks":ticks,"clip":clip,"rate":rate,"pos":str(enemy.global_position),"los":enemy._line_of_sight(hero.global_position),"damage":hero.damage}))
 enemy._animation.active=true
 stage+=1;busy=false
