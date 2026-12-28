extends SceneTree
const Player=preload("res://gameplay/player.gd")
const Power=preload("res://gameplay/counterpart.gd")
const Ghost=preload("res://gameplay/counterpart_visual.gd")
var actor:CharacterBody3D;var ghost:Node3D;var power:RefCounted;var world:Node3D;var checks:=0;var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:
 checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l);if not ok:fails.append(l)
func step(eligible:=true)->void:await physics_frame;power.tick(1.0/60.0,eligible)
func ticks(n:int,eligible:=true)->void:
 for i in n:await step(eligible)
func walk(at:Vector3)->bool:
 for i in 400:
  var d:=Vector3(at.x-actor.global_position.x,0,at.z-actor.global_position.z)
  if d.length()<.20:actor.touch_move=Vector2.ZERO;await ticks(12);return true
  var l:=actor.global_basis.inverse()*d.limit_length(1);actor.touch_move=Vector2(l.x,l.z);await step()
 actor.touch_move=Vector2.ZERO;return false
func run()->void:
 world=Node3D.new();root.add_child(world);var floor:=StaticBody3D.new();floor.collision_layer=1;var shape:=BoxShape3D.new();shape.size=Vector3(16,.4,16);var c:=CollisionShape3D.new();c.shape=shape;floor.add_child(c);floor.position.y=-.2;world.add_child(floor)
 actor=Player.new();actor.position=Vector3(0,.05,3);actor.active=true;actor.energy_recovery=0.0;world.add_child(actor)
 ghost=Ghost.new();world.add_child(ghost);power=Power.new();power.bind(actor,ghost,Rect2(-7,-7,14,14));await ticks(12)
 check(ghost.ready_ok and ghost.animation!=null and ghost.animation.get_animation_list().size()==5,"actual original Saqr LOD and five imported clips")
 var tris:=0;var surfaces:=0
 for part in ghost.model.find_children("*","MeshInstance3D",true,false):
  check(part.material_override==ghost.material and part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"one shared ghost shader per original articulated mesh")
  surfaces+=part.mesh.get_surface_count()
  for i in part.mesh.get_surface_count():
   var a:Array=part.mesh.surface_get_arrays(i);var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array();tris+=int((idx.size() if idx.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3)
 check(tris==5134 and surfaces==15 and ghost.find_children("*","CollisionObject3D",true,false).is_empty(),"five-thousand-triangle original projection, no collision or target body")
 power.request();await ticks(2);check(await walk(Vector3(-2,.02,0)),"record actual player movement")
 await ticks(130);power.request();await ticks(2);check(power.state=="ready","real route recording ready")
 power.request();await ticks(25);check(power.state=="playing" and ghost.visible and ghost.current_clip.ends_with("Walk"),"actual playback displays original walk animation")
 var pos:Vector3=ghost.global_position;var t:float=ghost.animation.current_animation_position;await ticks(35,false)
 check(ghost.global_position==pos and ghost.animation.speed_scale==0.0 and absf(ghost.animation.current_animation_position-t)<.04,"pause freezes actual projection animation and path")
 await ticks(40);check(ghost.animation.speed_scale>0,"resuming restores animation rate")
 ghost.set_reduced_motion(true);check(float(ghost.material.get_shader_parameter("motion_gain"))==0,"reduced motion disables moving shader bands")
 await ticks(65);check(ghost.current_clip.ends_with("Idle"),"recorded hold displays idle not walking in place")
 await ticks(200);check(not ghost.visible and power.state=="idle","projection expires with no active body")
 print("COUNTERPART_VISUAL_GATE ",checks-fails.size(),"/",checks," failures=",JSON.stringify(fails)," triangles=",tris," surfaces=",surfaces)
 world.queue_free();await process_frame;quit(1 if fails else 0)
