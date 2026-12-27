extends SceneTree
const Enemy=preload("res://gameplay/enemy.gd")
const Player=preload("res://gameplay/player.gd")
var count:=0
var fail:=0
var stage:Node3D
var hero:CharacterBody3D
func check(b:bool,label:String)->void:
 count+=1;print("CHECK ","PASS " if b else "FAIL ",label)
 if not b:fail+=1
func tick(n:int)->void:
 for i in range(n):await physics_frame
func _initialize()->void:call_deferred("run")
func run()->void:
 stage=Node3D.new();root.add_child(stage)
 var floor=StaticBody3D.new();floor.collision_layer=1
 var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(100,0.5,100);shape.shape=box;shape.position.y=-0.25;floor.add_child(shape);stage.add_child(floor)
 hero=Player.new();stage.add_child(hero);hero.global_position=Vector3(0,.05,0);hero.active=false
 for kind:String in ["patrol","erased","beast","rust","silence","zero","captain"]:
  var e=Enemy.new();e.configure(kind,hero,1.0);stage.add_child(e);e.global_position=Vector3(0,.05,-37)
  await tick(35)
  check(e.lod_level==1 and e.visual_source.contains("lod1/"),kind+" far uses actual LOD1")
  var hp:float=e.health;var body_shape:Shape3D=e._collider.shape
  var body_pos:Vector3=e.global_position
  var phase:int=e.phase
  hero.global_position=Vector3(0,.05,-29);await tick(40)
  check(e.lod_level==0 and not e.visual_source.contains("lod1/"),kind+" near uses V2 close")
  check(e.health==hp and e.phase==phase and e._collider.shape==body_shape and e.global_position.distance_to(body_pos)<0.6,kind+" swap preserves health, phase, collider, physics")
  check(e._animation!=null and e._animation.has_animation(e._animation_clip),kind+" animation preserved")
  # Hold in hysteresis band; no toggle.
  var before:int=e.lod_switches
  var mid:float=27.0 if e.is_boss else 20.0
  hero.global_position=Vector3(0,.05,-37+mid);await tick(60)
  check(e.lod_switches==before,kind+" hysteresis prevents repeated switch")
  hero.set_meta("graphics_preset","performance");hero.global_position=Vector3(0,.05,-37+mid+1.5);await tick(35)
  if (mid+1.5)>(24 if e.is_boss else 16):
   check(e.lod_level==1,kind+" performance preset lowers threshold")
  e.queue_free();await tick(3);hero.set_meta("graphics_preset","balanced");hero.global_position=Vector3(0,.05,0)
 check(hero.gear_authored and hero.gear_animation!=null,"actual FPP gauntlet asset loaded")
 hero.set_perspective("fpp");hero.animate_attack("magnet");await tick(4)
 check(hero.gear_animation.current_animation.to_lower().contains("magnet"),"FPP actual magnet animation")
 print("LOD_GATE ",count-fail,"/",count)
 stage.queue_free();await process_frame;OS.delay_msec(500);quit(0 if fail==0 else 1)
