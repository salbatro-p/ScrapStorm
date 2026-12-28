extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 await _reset(Vector3.ZERO)
 var foes:Array[ScrapEnemy]=[]
 for center in [Vector3(8,0,0),Vector3(-8,0,0),Vector3(0,0,8),Vector3(0,0,-8),Vector3(8,0,8),Vector3(-8,0,-8)]:
  for x in [-2.,2.]:_static_box(center+Vector3(x,3,0),Vector3(.4,6,4.4))
  for z in [-2.,2.]:_static_box(center+Vector3(0,3,z),Vector3(4.4,6,.4))
  var e:=_enemy("patrol",center+Vector3(0,.015,0))
  foes.append(e)
 var prev:=0
 var max_sweeps:=0
 var samples:Array[int]=[]
 var start:=Time.get_ticks_usec()
 for i in 480:
  await physics_frame
  var sweeps:=0
  for e in foes:sweeps+=e.corner_sweeps
  max_sweeps=maxi(max_sweeps,sweeps-prev)
  samples.append(sweeps-prev)
  prev=sweeps
 var runtime:=Time.get_ticks_usec()-start
 var counts:Array[int]=[]
 for e in foes:counts.append(e.corner_searches)
 _check(max_sweeps<=16 and max_sweeps>0,"global budget limits actual swept-body queries to 16 per physics frame")
 _check(counts.min()>0,"no starvation across six concurrently stuck enemies")
 _check(counts.max()<=5,"failed routes back off")
 _check(_player.damage==0.0,"no damage through enclosure cover")
 print("CORNER_BUDGET ",JSON.stringify({"searches":counts,"max_sweeps_per_frame":max_sweeps,"total_sweeps":prev,"frames":samples.size(),"local_wall_usec":runtime,"checks":_checks,"failures":_fails}))
 await _reset();_world.queue_free();await process_frame
 quit(0 if _fails.is_empty() else 1)
