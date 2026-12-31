extends SceneTree
const Player=preload("res://gameplay/player.gd")
var cases:Array=[]
func _initialize():call_deferred("go")
func ticks(n:int):
 for i in n:await physics_frame
func get_skeleton(n:Node3D)->Skeleton3D:
 for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
  if m.skin!=null:return m.get_node_or_null(m.skeleton) as Skeleton3D
 return null
func points(sk:Skeleton3D)->Array[Vector3]:
 sk.force_update_all_bone_transforms()
 var res:Array[Vector3]=[]
 for i in sk.get_bone_count():res.append(sk.get_bone_global_pose(i).origin)
 return res
func dist(a:Array[Vector3],b:Array[Vector3])->float:
 var m:=0.
 for i in a.size():m=maxf(m,a[i].distance_to(b[i]))
 return m
func go():
 root.size=Vector2i(1280,720)
 var stage=Node3D.new();root.add_child(stage)
 var p=Player.new();stage.add_child(p);p.active=true;await ticks(3)
 p.set_physics_process(false);p.set_process(false)
 for which in ["primary","support"]:
  var model:Node3D=p.gear_model if which=="primary" else p.support_model
  var anim:AnimationPlayer=p.gear_animation if which=="primary" else p.support_animation
  var sk:=get_skeleton(model)
  if sk==null:print("V91_BLEND_GATE FAIL missing skeleton");quit(1);return
  anim.active=true;anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  for a in ["Strike","Magnet","Pulse","Shield"]:
   for b in ["Strike","Magnet","Pulse","Shield"]:
    if a==b:continue
    anim.stop();anim.play(a,0.0);anim.advance(0.)
    anim.seek(anim.get_animation(a).length*.5,true);anim.advance(0.)
    var prev:=points(sk)
    if which=="primary":p._play_gear(b)
    else:p._play_support(b)
    var immediately:bool=str(anim.current_animation)==b
    var moves:Array[float]=[]
    for i in 18:
     anim.advance(1./60.);var nxt:=points(sk);moves.append(dist(prev,nxt));prev=nxt
    cases.append({"hand":which,"from":a,"to":b,"immediate_clip":immediately,"max_first_8_frame_joint_step_m":moves.slice(0,8).max(),"steps_m":moves})
 print("V91_BLEND_GATE ",JSON.stringify({"cases":cases,"scope":"real Godot native skeleton frame advances, visual clip interruption, not attack timing"}))
 quit()
