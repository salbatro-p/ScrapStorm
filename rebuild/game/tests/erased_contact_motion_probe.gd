extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 await _reset(Vector3(0,0,-15))
 _player.set_meta("graphics_preset","quality")
 var e:=_enemy("erased",Vector3(0,.015,6))
 var left=e._model.find_child("Foot_L",true,false) as Node3D
 var right=e._model.find_child("Foot_R",true,false) as Node3D
 var last:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
 var last_contact:Array[bool]=[false,false]
 var rows:Array=[]
 for i in 360:
  await physics_frame;await process_frame
  var clip:=String(e._animation_clip)
  var is_moving:bool=e.state==Enemy.State.SEEK and e._horizontal(e.get_real_velocity()).length()>1.5 and (clip=="Walk" or clip=="StrideRun")
  var local_phase:=fposmod(e._animation.current_animation_position,1.0)
  for j in 2:
   var n:Node3D=left if j==0 else right
   var world:=n.global_position
   var p:=e._model.to_local(world)
   var contact:=absf(p.y-.1325)<.02
   if is_moving and contact and last_contact[j]:
    var slip:=e._horizontal(world-last[j]).length()*60.
    rows.append({"clip":clip,"step":i,"foot":j,"phase":local_phase,"slip_mps":slip,"body_mps":e._horizontal(e.get_real_velocity()).length()})
   last[j]=world;last_contact[j]=is_moving and contact
 print("CONTACT_MOTION ",JSON.stringify(rows))
 await _reset();_world.queue_free();await process_frame;quit(0)
