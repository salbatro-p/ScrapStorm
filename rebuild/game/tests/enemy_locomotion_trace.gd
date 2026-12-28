extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 var traj:Array=[]
 for role in ["patrol","erased","beast","rust","captain","cartographer","gyrekeeper"]:
  await _reset(Vector3(-5,0,5))
  _static_box(Vector3(0,3,-2),Vector3(.4,6,6))
  _static_box(Vector3(2,3,0),Vector3(4,6,.4))
  var radius:float=Catalog.get_profile(role).radius
  var e:=_enemy(role,Vector3(radius+.27,.015,-radius-.27))
  var rows:Array=[]
  for i in 420:
   await physics_frame
   if i%6==0:
    rows.append([i,e.global_position.x,e.global_position.y,e.global_position.z,e.rotation.y,e.state,e.health,_player.damage])
  traj.append({"role":role,"data":rows})
 print("MOTION_TRACE ",JSON.stringify(traj))
 await _reset();_world.queue_free();await process_frame;quit(0)
