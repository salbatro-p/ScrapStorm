extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 var rows:Array[Dictionary]=[]
 for role in ["patrol","erased","beast","rust","captain","cartographer","gyrekeeper"]:
  # Reachable target across a straight clear lane: capture actual velocity,
  # animation rate and facing over the acceleration + regular locomotion.
  await _reset(Vector3(0,0,-14))
  var e:=_enemy(role,Vector3(0,.015,5))
  var move_ticks:=0;var walk_ticks:=0;var mean_rate:=0.;var mean_speed:=0.;var turn_gap:=0.;var count:=0
  for i in 240:
   await physics_frame
   if e.state==Enemy.State.SEEK and e._horizontal(e.get_real_velocity()).length()>.3:
    move_ticks+=1
    if (String(e._animation_clip).to_lower().contains("walk") or String(e._animation_clip).to_lower().contains("striderun")):walk_ticks+=1
    mean_rate+=e._animation_rate;mean_speed+=e._horizontal(e.get_real_velocity()).length()
  # Enclosed obstacle: actual motion near zero. Requested velocity is not
  # ground speed, so a walk clip continuing here looks like a treadmill.
  await _reset(Vector3(8,0,0))
  for x in [-2.,2.]:_static_box(Vector3(x,3,0),Vector3(.4,6,4.4))
  for z in [-2.,2.]:_static_box(Vector3(0,3,z),Vector3(4.4,6,.4))
  e=_enemy(role,Vector3(0,.015,0))
  var still_ticks:=0;var still_walk:=0;var still_time:=0.
  var history:Array[Vector3]=[]
  for i in 360:
   var before:=e.global_position
   await physics_frame
   history.append(e.global_position)
   if history.size()>16:history.pop_front()
   var motion:=e._horizontal(e.global_position-history[0]).length()/.25
   if history.size()==16 and e.state==Enemy.State.SEEK and motion<.20:
    still_time+=1./60.
    if still_time>.16:
     still_ticks+=1
     if (String(e._animation_clip).to_lower().contains("walk") or String(e._animation_clip).to_lower().contains("striderun")):still_walk+=1
   else:still_time=0.
  rows.append({"role":role,"moving_ticks":move_ticks,"moving_walk_ticks":walk_ticks,"mean_actual_speed":mean_speed/maxi(1,move_ticks),"mean_animation_rate":mean_rate/maxi(1,move_ticks),"stationary_ticks":still_ticks,"stationary_walk_ticks":still_walk,"damage":_player.damage})
 for r in rows:
  _check(r.stationary_walk_ticks<=5,"blocked idle transition limit in original 6s fixture "+r.role)
  _check(r.moving_ticks>=25 and r.moving_walk_ticks>=int(r.moving_ticks*.90),"moving walk "+r.role)
  _check(is_zero_approx(r.damage),"no attack through enclosure "+r.role)
  if r.stationary_ticks>=100:
   _check(true,"sufficient observed stationary samples "+r.role)
  else:
   # The wide body can keep pacing in the original box depending on orbit.
   # Use an independent real-collision negative control scaled to its radius,
   # not a forced zero velocity or a reduced sample minimum.
   await _reset(Vector3(8,0,0))
   var half:float=float(Catalog.get_profile(r.role).radius)+.30
   for x in [-half,half]:_static_box(Vector3(x,3,0),Vector3(.4,6,half*2+.4))
   for z in [-half,half]:_static_box(Vector3(0,3,z),Vector3(half*2+.4,6,.4))
   var e:=_enemy(r.role,Vector3(0,.015,0))
   var history:Array[Vector3]=[];var still_time:=0.;var count:=0;var walking:=0
   for i in 360:
    await physics_frame
    history.append(e.global_position)
    if history.size()>16:history.pop_front()
    var speed:=e._horizontal(e.global_position-history[0]).length()/.25
    if history.size()==16 and e.state==Enemy.State.SEEK and speed<.20:
     still_time+=1./60.
     if still_time>.16:
      count+=1
      if String(e._animation_clip).to_lower().contains("walk") or String(e._animation_clip).to_lower().contains("striderun"):walking+=1
    else:still_time=0.
   print("SUPPLEMENTAL_STILL ",JSON.stringify({"role":r.role,"samples":count,"walking":walking,"damage":_player.damage}))
   _check(count>=100 and walking<=5 and is_zero_approx(_player.damage),"sufficient observed stationary samples in radius-aware enclosure "+r.role)
 await _reset();_world.queue_free();await process_frame
 print("LOCOMOTION_PROBE ",JSON.stringify(rows))
 print("LOCOMOTION_GATE ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
