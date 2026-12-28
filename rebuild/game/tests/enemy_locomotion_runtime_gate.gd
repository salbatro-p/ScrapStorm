extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 await _reset(Vector3(0,0,-14))
 var e:=_enemy("patrol",Vector3(0,.015,5))
 await _ticks(110)
 _check(e.state==Enemy.State.SEEK and e._loc_walking,"real movement starts walk")
 var normal_speed:=e._loc_motion.length()
 var normal_rate:=e._animation.speed_scale
 _check(absf(normal_rate-normal_speed/3.2)<.04,"normal effective playback tracks measured velocity")
 e.apply_slow(2.,.4)
 await _ticks(35)
 var slow_speed:=e._loc_motion.length();var slow_rate:=e._animation.speed_scale
 _check(slow_speed<normal_speed*.65 and slow_speed>normal_speed*.25,"physical slow-time observed")
 _check(absf(slow_rate-slow_speed/3.2)<.07,"slow-time applied exactly once to walk playback")
 var old_speed:=e._loc_motion
 var old_pos:=e.global_position;var old_yaw:=e._model.rotation.y
 paused=true
 for i in 18:await process_frame
 _check(e._loc_motion==old_speed and e.global_position.distance_to(old_pos)<.001 and is_equal_approx(e._model.rotation.y,old_yaw),"Pause freezes visual movement computation")
 paused=false
 await _reset(Vector3(-5,0,5))
 _static_box(Vector3(0,3,-2),Vector3(.4,6,6))
 _static_box(Vector3(2,3,0),Vector3(4,6,.4))
 e=_enemy("patrol",Vector3(.75,.015,-.75))
 var facing_samples:=0;var aligned_samples:=0;var max_offset:=0.;var saw_clear:=false
 var lock_count:=0;var pose_safe:=true
 for i in 420:
  await physics_frame
  if e.state==Enemy.State.SEEK and not e._cached_visibility and not e._corner_path.is_empty() and e._loc_motion.length()>.5:
   var world_forward:=e._horizontal(-e._model.global_transform.basis.z).normalized()
   var dot:=world_forward.dot(e._loc_motion.normalized())
   facing_samples+=1
   if dot>.5:aligned_samples+=1
   max_offset=maxf(max_offset,absf(e._model.rotation.y))
  if e._line_of_sight(_player.global_position):saw_clear=true
  if e.state in [Enemy.State.WINDUP,Enemy.State.ACTIVE]:
   lock_count+=1
   pose_safe=pose_safe and absf(e._model.rotation.y)<.001 and e._animation_locked
 _check(facing_samples>=12 and aligned_samples>=int(facing_samples*.70),"visual body faces actual detour after blend")
 _check(max_offset>.4 and saw_clear,"visual offset is meaningful and actor really rounds cover")
 _check(lock_count>0 and pose_safe,"committed attack restores exact visual alignment and locked pose")
 _check(e._animation_clip!=&"","actual imported clips used")
 print("LOCOMOTION_RUNTIME_METRICS ",JSON.stringify({"normal_speed":normal_speed,"normal_rate":normal_rate,"slow_speed":slow_speed,"slow_rate":slow_rate,"facing_samples":facing_samples,"aligned_samples":aligned_samples,"max_offset":max_offset,"attack_lock_samples":lock_count}))
 await _reset();_world.queue_free();await process_frame
 print("LOCOMOTION_RUNTIME_GATE ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
