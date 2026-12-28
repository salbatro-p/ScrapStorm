extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 var report:Array=[]
 for role in ["rust","captain","silence","zero"]:
  await _reset(Vector3(0,0,-12));_player.set_meta("graphics_preset","quality")
  var e:=_enemy(role,Vector3(0,.015,4))
  var left=e._model.find_child("Foot_L",true,false) as Node3D;var right=e._model.find_child("Foot_R",true,false) as Node3D
  var rest:Array[float]=[e._model.to_local(left.global_position).y,e._model.to_local(right.global_position).y]
  var last:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO];var last_contact:Array[bool]=[false,false]
  var samples:Array=[];var trace:Array=[]
  for i in 540:
   await physics_frame;await process_frame
   var clip:=String(e._animation_clip)
   var speed:=e._horizontal(e.get_real_velocity()).length()
   var moving:bool=e.state==Enemy.State.SEEK and speed>1.15 and (clip=="Walk" or clip=="StrideRun")
   if i%6==0:trace.append([e.global_position.x,e.global_position.y,e.global_position.z,e.rotation.y,e.state,e.health,_player.damage])
   for j in 2:
    var f:Node3D=left if j==0 else right;var world:=f.global_position;var p:=e._model.to_local(world)
    var contact:=absf(p.y-rest[j])<.02
    if moving and contact and last_contact[j]:samples.append({"clip":clip,"slip":e._horizontal(world-last[j]).length()*60.,"speed":speed})
    last[j]=world;last_contact[j]=moving and contact
  report.append({"role":role,"trace":trace,"samples":samples})
 print("ROLE_MOTION ",JSON.stringify(report))
 await _reset();_world.queue_free();await process_frame;quit(0)
