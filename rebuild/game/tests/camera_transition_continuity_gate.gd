extends SceneTree
const Player=preload("res://gameplay/player.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func frame()->void:await physics_frame
func run()->void:
 root.size=Vector2i(1280,720)
 var stage:=Node3D.new();root.add_child(stage)
 var floor:=StaticBody3D.new();var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(60,.4,60);c.shape=box;c.position.y=-.2;floor.add_child(c);stage.add_child(floor)
 var p:=Player.new();stage.add_child(p);p.active=true
 for i in 12:await frame()
 for mode in ["tpp","fpp"]:
  p.set_perspective(mode);var max_delta:=0.0;var max_y:=0.0;var empty:=0;var wrong_dir:=0
  var prev:Vector3=p.to_local(p.camera.global_position);var prev_blend:float=p.camera_blend;var prev_y:float=p.camera.position.y
  for i in 30:
   await frame()
   var now:Vector3=p.to_local(p.camera.global_position)
   max_delta=maxf(max_delta,now.distance_to(prev));max_y=maxf(max_y,absf(p.camera.position.y-prev_y))
   if not p.avatar.visible and not p.first_person_gear.visible:empty+=1
   if (mode=="tpp" and p.camera_blend+0.00001<prev_blend) or (mode=="fpp" and p.camera_blend-0.00001>prev_blend):wrong_dir+=1
   prev=now;prev_blend=p.camera_blend;prev_y=p.camera.position.y
  ck(max_delta<.30,mode+" actual boom travel per physics frame bounded "+str(max_delta))
  ck(max_y<.009,mode+" no vertical viewpoint pop "+str(max_y))
  ck(empty==0,mode+" no empty character/viewmodel handoff frames "+str(empty))
  ck(wrong_dir==0,mode+" monotonic interpolation")
  ck(absf(p.camera_blend-(1.0 if mode=="tpp" else 0.0))<.001,mode+" stable final camera")
 p.set_perspective("tpp")
 for i in 7:await frame()
 var before=p.camera_blend
 p.set_perspective("fpp");ck(is_equal_approx(before,p.camera_blend),"mid-transition reversal preserves current interpolation")
 var max_reverse:=0.0;var prev:Vector3=p.to_local(p.camera.global_position)
 for i in 30:
  await frame();var now:Vector3=p.to_local(p.camera.global_position);max_reverse=maxf(max_reverse,now.distance_to(prev));prev=now
 ck(max_reverse<.30 and p.camera_blend<.001,"mid-transition reversal no teleport or stale state "+str(max_reverse))
 stage.queue_free();await process_frame
 print("CAMERA_TRANSITION_CONTINUITY_GATE ",checks-failures,"/",checks)
 quit(1 if failures else 0)
