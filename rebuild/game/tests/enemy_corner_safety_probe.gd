extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 # Fully enclosing cover, no reachable route. The search must remain bounded,
 # preserve collisions and not fake damage/teleport to the player.
 await _reset(Vector3(8,0,0))
 for x in [-2.,2.]:_static_box(Vector3(x,3,0),Vector3(.4,6,4.4))
 for z in [-2.,2.]:_static_box(Vector3(0,3,z),Vector3(4.4,6,.4))
 var stuck:=_enemy("patrol",Vector3(1.35,.015,0))
 await _ticks(360)
 print("ENCLOSED searches=",stuck.corner_searches," sweeps=",stuck.corner_sweeps)
 _check(stuck.corner_searches>0,"enclosed actor tries bounded recovery")
 _check(stuck.corner_searches<=4 and stuck.corner_sweeps<=350,"unsolvable path retries capped")
 _check(absf(stuck.global_position.x)<1.8 and absf(stuck.global_position.z)<1.8,"no teleport or wall crossing")
 _check(_player.damage==0.0,"no damage through cover")
 # Pause during a real route and ensure no new work or horizontal movement.
 await _reset(Vector3(-5,0,5))
 _static_box(Vector3(0,3,-2),Vector3(.4,6,6))
 _static_box(Vector3(2,3,0),Vector3(4,6,.4))
 var actor:=_enemy("patrol",Vector3(.75,.015,-.75))
 for i in 230:
  await physics_frame
  if actor.corner_searches>0 and not actor._corner_open.is_empty():break
 _check(actor.corner_searches>0,"real search starts")
 var old_sweeps:=actor.corner_sweeps
 var old_pos:=actor.global_position
 paused=true
 for i in 20:await process_frame
 _check(actor.corner_sweeps==old_sweeps and actor.global_position.distance_to(old_pos)<.002,"pause freezes search and motion")
 paused=false
 await _ticks(300)
 _check(actor._line_of_sight(_player.global_position),"resume completes actual detour")
 _check(actor.global_position.y>-.15,"resume remains on floor")
 # Combat-specific Cinder safety remains the original policy, not the generic planner.
 await _reset(Vector3(-5,0,5))
 _static_box(Vector3(0,3,-2),Vector3(.4,6,6))
 _static_box(Vector3(2,3,0),Vector3(4,6,.4))
 var guarded:=_enemy("gyrekeeper",Vector3(1.55,.015,-1.55))
 guarded.set_cinder_edge_policy(true,Vector3(3,0,3),[Vector2(20,25)])
 await _ticks(300)
 _check(guarded.corner_searches==0,"Cinder edge policy isolated from generic path search")
 await _reset();_world.queue_free();await process_frame
 print("CORNER_SAFETY_GATE ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
