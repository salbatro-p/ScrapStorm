extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 await _reset(Vector3(8,0,0))
 for n in _actors:
  if is_instance_valid(n):n.queue_free()
 _actors.clear()
 await _ticks(4)
 # A terrain gap 0.7m wide, compared against solid nearby pavement.
 _static_box(Vector3(-4.1,-.5,0),Vector3(8.2,1,10))
 _static_box(Vector3(4.8,-.5,0),Vector3(8.2,1,10))
 var e:=_enemy("patrol",Vector3(-2,.02,0))
 await _ticks(4)
 _check(e._corner_supported_segment(Vector3(-2,.02,0),Vector3(1.45,0,0)),"continuous real floor accepted")
 _check(not e._corner_supported_segment(Vector3(-.65,.02,0),Vector3(1.45,0,0)),"real 0.7m gap rejected")
 _check(not e._corner_supported_segment(Vector3(-.45,.02,1),Vector3(1.45,0,1.45)),"diagonal ledge crossing rejected")
 _check(not e._corner_supported_segment(Vector3(-2,.02,4.6),Vector3(0,0,1.45)),"outside floor rejected")
 await _reset();_world.queue_free();await process_frame
 print("CORNER_SUPPORT_GATE ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
