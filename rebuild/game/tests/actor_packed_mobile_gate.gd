extends SceneTree
const Budget=preload("res://gameplay/render_budget.gd")
const Player=preload("res://gameplay/player.gd")
const Enemy=preload("res://gameplay/enemy.gd")
var checks:=0;var fail:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fail+=1;printerr("FAIL ",label)
func measures(actor:Node3D)->Dictionary:
 var surfaces:=0;var tri:=0;var meshes:=0
 for n in actor.find_children("*","MeshInstance3D",true,false):
  if n.mesh==null:continue
  meshes+=1;surfaces+=n.mesh.get_surface_count()
  for i in n.mesh.get_surface_count():
   var indices:PackedInt32Array=n.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
   tri+=indices.size()/3
 return {"meshes":meshes,"surfaces":surfaces,"triangles":tri}
func tick(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 var stage=Node3D.new();root.add_child(stage)
 for kind in ["hero","nora","zez","erased","beast","rust","silence","zero","captain","witness","tidewarden"]:
  var path:=Budget.actor_path(kind,false)
  var pack:=load(path) as PackedScene
  var actor:=pack.instantiate() as Node3D;stage.add_child(actor)
  Budget.mark_actor(actor,kind,path)
  var before:=measures(actor)
  var animations=actor.find_children("*","AnimationPlayer",true,false)
  check(animations.size()==1,kind+" original animation player")
  var ap:AnimationPlayer=animations[0];var clips:=ap.get_animation_list();var sample:=clips[0]
  ap.play(sample);ap.seek(.28,true)
  var time:=ap.current_animation_position;var clip:=ap.current_animation;var active:=ap.is_playing();var tracked:=actor.find_children("*","MeshInstance3D",true,false)
  check(Budget.set_actor_profile(actor,true),kind+" actual live mobile resource swap")
  var after:=measures(actor)
  check(after.meshes==before.meshes and after.triangles==before.triangles,kind+" exact geometry budget")
  check(after.surfaces<before.surfaces,kind+" actual surface reduction")
  check(actor.find_children("*","AnimationPlayer",true,false)[0]==ap and ap.current_animation==clip and ap.is_playing()==active and is_equal_approx(ap.current_animation_position,time),kind+" exact current animation and time")
  check(actor.find_children("*","MeshInstance3D",true,false)==tracked,kind+" live nodes retained")
  check(Budget.set_actor_profile(actor,false) and measures(actor)==before,kind+" exact Quality resource restoration")
  print("ACTOR_PACKED ",kind," ",JSON.stringify({"original":before,"mobile":after}))
  actor.queue_free();await process_frame
 var player:=Player.new();player.set_meta("graphics_preset","performance");stage.add_child(player);player.active=false
 check(str(player.hero_actor.get_meta("actor_mesh_profile")).contains("/mobile/"),"player loads mobile profile directly")
 var foe:=Enemy.new();foe.position=Vector3(0,0,-30);foe.configure("erased",player,1);stage.add_child(foe)
 check(foe.lod_level==1 and foe.visual_source.contains("lod1/"),"far spawn directly uses LOD1 without first full actor")
 player.position=Vector3(0,0,-25);await tick(40)
 check(foe.lod_level==0 and foe.visual_source.contains("/mobile/"),"near enemy loads packed original topology")
 var hp:=foe.health;var capsule:=foe._collider.shape
 foe.set_render_budget(false)
 check(foe.visual_source=="res://assets/characters/erased.glb" and foe.health==hp and foe._collider.shape==capsule,"quality restoration preserves state and collider")
 print("ACTOR_PACKED_GATE ",checks-fail,"/",checks)
 stage.queue_free();await process_frame;OS.delay_msec(500);quit(0 if fail==0 else 1)
