extends "res://tests/enemy_behavior_test.gd"
## Native physics comparison of baseline and new opponent decisions.
## Fixtures may set initial position and introduce cover; thereafter player and enemies move through physics.
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 var report_baseline:bool="--report-baseline" in OS.get_cmdline_user_args()
 var results:Dictionary={}
 # Idle at a distant target: the new actor actually moves among local watch points,
 # rather than remaining stationary until the exact range trigger.
 await _reset(Vector3(0,0,-40))
 var observer:=_enemy("patrol",Vector3(0,.015,0))
 var start:=observer.global_position
 var travel:=0.0
 for i in 420:
  var before:=observer.global_position
  await physics_frame
  travel+=Vector2(observer.global_position.x-before.x,observer.global_position.z-before.z).length()
 results["idle_travel_m"]=travel
 results["idle_displacement_m"]=observer.global_position.distance_to(start)
 print("TACTIC_PATROL ",JSON.stringify(results))
 if not report_baseline:_check(travel>1.0 and observer.global_position.distance_to(start)<5.0 and _player.hits==0,"bounded meaningful patrol while outside perception range")
 if not report_baseline:
  await _reset(Vector3(0,0,-65))
  observer=_enemy("patrol",Vector3(0,.015,0))
  await _ticks(180)
  _check(observer.tactical_intent=="dormant" and observer.perception_samples==0 and observer.corner_searches==0,"distant normal actor suppresses tactical sensing and navigation")
 # Acquire visible player, then introduce physical barrier. Walk away using body physics.
 await _reset(Vector3(0,0,-3))
 observer=_enemy("patrol",Vector3(0,.015,7.5))
 await _ticks(90)
 var known:=_player.global_position
 var had_sight:=observer._line_of_sight(known)
 _static_box(Vector3(0,3,1.5),Vector3(32,6,.5))
 await _ticks(20)
 var hidden_start:=observer.global_position
 for i in 120:
  _player.velocity=Vector3(0,0,-3.0)
  _player.move_and_slide()
  await physics_frame
 _player.velocity=Vector3.ZERO
 var hidden_player:=_player.global_position
 var actual_hidden:=not observer._line_of_sight(hidden_player)
 var memory_error:=-1.0
 var changed:=-1.0
 if "remembered_target" in observer:
  memory_error=observer.remembered_target.distance_to(known)
  changed=observer.remembered_target.distance_to(hidden_player)
 print("TACTIC_MEMORY ",JSON.stringify({"had_sight":had_sight,"occluded":actual_hidden,"known":str(known),"player_hidden":str(hidden_player),"remembered_error_m":memory_error,"difference_from_hidden_player_m":changed,"enemy_motion_m":observer.global_position.distance_to(hidden_start),"hits":_player.hits}))
 if not report_baseline:
  _check(had_sight and actual_hidden and memory_error<.05 and changed>4.5,"stale sight does not track hidden player")
  _check(_player.hits==0,"cover prevents harm")
 await _ticks(660)
 if "tactical_intent" in observer:
  print("TACTIC_FORGET ",JSON.stringify({"intent":observer.tactical_intent,"source":observer.perception_source,"remaining":observer.memory_remaining,"position":str(observer.global_position)}))
  _check(observer.memory_remaining==0.0 and observer.perception_source=="none" and observer.tactical_intent in ["patrol","return","watch"],"lost clue expires and patrol resumes")
 if not report_baseline:
  # Real fast motion behind close cover creates only a coarse clue, never an attack.
  await _reset(Vector3(-1.1,0,-2.0))
  _static_box(Vector3(0,3,0),Vector3(20,6,.4))
  observer=_enemy("patrol",Vector3(0,.015,2.0))
  await _ticks(65)
  for i in 23:
   _player.velocity=Vector3(3.0,0,0);_player.move_and_slide();await physics_frame
  _player.velocity=Vector3.ZERO
  var noise:=observer.remembered_target
  print("TACTIC_NOISE ",JSON.stringify({"source":observer.perception_source,"clue":str(noise),"actual":str(_player.global_position),"hits":_player.hits}))
  _check(observer.perception_source=="movement" and noise.x==snappedf(noise.x,2.0) and noise.z==snappedf(noise.z,2.0) and _player.hits==0,"close movement behind cover yields coarse non-damaging clue")
 # Measure identifiable behavior for real enemy body locomotion at range.
 await _reset(Vector3.ZERO)
 var raider:=_enemy("erased",Vector3(0,.015,13.0))
 await _ticks(62)
 start=raider.global_position
 await _ticks(60)
 var travel_delta:=raider.global_position-start
 print("TACTIC_FLANK ",JSON.stringify({"lateral_m":absf(travel_delta.x),"forward_m":-travel_delta.z,"total_m":travel_delta.length()}))
 if not report_baseline:
  _check(absf(travel_delta.x)>1.1 and -travel_delta.z>2.0 and raider.tactical_intent=="flank","Erased chooses coherent converging flank")
 # Hound charges a stationary target, who then dodges; read actual recovery, not an assigned state.
 await _reset(Vector3.ZERO)
 var hound:=_enemy("beast",Vector3(0,.015,6.5))
 var windup:=await _wait_state(hound,Enemy.State.WINDUP,240)
 if not report_baseline:_check(windup and hound.attack_style=="charge","Hound initiates charge from appropriate distance")
 if windup:
  for i in 60:
   _player.velocity=Vector3(4.,0,0);_player.move_and_slide();await physics_frame
 _player.velocity=Vector3.ZERO
 var recovered:=await _wait_state(hound,Enemy.State.RECOVER,160)
 var missed:=_player.hits==0
 var seek:=await _wait_state(hound,Enemy.State.SEEK,160)
 # The dodge naturally ends at ~4 m, inside reset radius. Measure actual state and movement.
 var separation:=hound.global_position.distance_to(_player.global_position)
 await _ticks(20)
 var new_separation:=hound.global_position.distance_to(_player.global_position)
 var intent:String=hound.tactical_intent if "tactical_intent" in hound else "legacy"
 print("TACTIC_HOUND ",JSON.stringify({"windup":windup,"recover":recovered,"miss":missed,"seek":seek,"intent":intent,"separation_before":separation,"separation_after":new_separation}))
 if not report_baseline:
  _check(recovered and missed and seek,"charge remains committed and dodge succeeds")
  _check(intent=="reset_charge" and new_separation>separation+.1,"Hound physically repositions after missed charge")
 await _reset()
 _world.queue_free();await process_frame;OS.delay_msec(400);await process_frame
 print("TACTIC_SUMMARY ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
