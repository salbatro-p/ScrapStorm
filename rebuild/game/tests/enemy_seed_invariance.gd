extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 var dummy:Array[Node]=[]
 if "--allocate-noise" in OS.get_cmdline_user_args():
  for i in 73:
   var n:=Node.new();root.add_child(n);dummy.append(n)
 var data:Array=[]
 for role in ["patrol","erased","beast","rust","captain","cartographer","gyrekeeper"]:
  await _reset(Vector3(-5,0,5))
  _static_box(Vector3(0,3,-2),Vector3(.4,6,6))
  _static_box(Vector3(2,3,0),Vector3(4,6,.4))
  var radius:float=Catalog.get_profile(role).radius
  var e:=_enemy(role,Vector3(radius+.27,.015,-radius-.27))
  var rows:Array=[]
  var orbit:=e._orbit_sign;var cooldown:=e._cooldown
  for i in 420:
   await physics_frame
   if i%6==0:rows.append([e.global_position.x,e.global_position.y,e.global_position.z,e.rotation.y,e.state,e.health,_player.damage])
  data.append({"role":role,"orbit":orbit,"initial_cooldown":cooldown,"rows":rows})
 print("SEED_TRACE ",JSON.stringify(data))
 for n in dummy:n.queue_free()
 await _reset();_world.queue_free();await process_frame;OS.delay_msec(600);await process_frame;quit(0)
