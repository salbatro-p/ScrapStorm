extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 # Forward pursuit in real-world movement. Test clip choice, measured speed,
 # actual foot planted height (for imported model), and locked combat reset.
 await _reset(Vector3(0,0,-15))
 var e:=_enemy("erased",Vector3(0,.015,6));_player.set_meta("graphics_preset","quality")
 var run_samples:=0;var rate_errors:Array[float]=[];var attack_samples:=0;var root_reset_ok:=true
 for i in 480:
  await physics_frame
  if e.state==Enemy.State.SEEK and String(e._animation_clip).to_lower().contains("striderun"):
   run_samples+=1
   if e._loc_motion.length()>1.6:rate_errors.append(absf(e._animation.speed_scale-e._loc_motion.length()/1.652173913))
  if e.state in [Enemy.State.WINDUP,Enemy.State.ACTIVE]:
   attack_samples+=1
   var rig=e._model.find_child("erasedRig",true,false)
   if rig is Node3D:root_reset_ok=root_reset_ok and absf(rig.position.y)<.005
 _check(run_samples>30,"actual forward movement uses authored contact run")
 _check(not rate_errors.is_empty() and rate_errors.max()<.08,"effective contact speed follows actual world movement")
 _check(attack_samples>0 and root_reset_ok,"attack pose returns to original neutral root")
 # Explicit LOD/model variants: real imported clip and pose sample parity.
 var rows:Array=[]
 for prefix in ["","mobile/","lod1/"]:
  var p="res://assets/characters/"+prefix+"erased.glb"
  var model=(load(p) as PackedScene).instantiate() as Node3D;_world.add_child(model)
  var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
  var rig=model.find_child("erasedRig",true,false) as Node3D
  _check(ap.has_animation("StrideRun"),"variant imports new clip "+prefix)
  ap.play("StrideRun");ap.advance(0);ap.speed_scale=0.
  var pl:=model.find_child("Foot_L",true,false) as Node3D;var pr:=model.find_child("Foot_R",true,false) as Node3D
  var samples:Array=[]
  for j in 61:
   ap.seek(float(j)/60.,true);ap.advance(0);await process_frame
   var a=model.to_local(pl.global_position);var b=model.to_local(pr.global_position)
   samples.append([a.x,a.y,a.z,b.x,b.y,b.z,rig.position.y])
  rows.append(samples)
  ap.play("Attack",0);ap.advance(0);await process_frame
  _check(absf(rig.position.y)<.005,"variant returns neutral root before attack "+prefix)
  ap.play("Idle",0);ap.advance(0);await process_frame
  _check(absf(rig.position.y)<.005,"variant returns neutral root for idle "+prefix)
  model.queue_free();await process_frame
 var max_variant_error:=0.
 for i in range(1,rows.size()):
  for j in rows[0].size():
   for k in rows[0][j].size():max_variant_error=maxf(max_variant_error,absf(rows[0][j][k]-rows[i][j][k]))
 _check(max_variant_error<.002,"near/mobile/LOD actual pose samples agree")
 var height_errors:Array[float]=[]
 var speed_errors:Array[float]=[]
 for side in 2:
  var off:=side*3
  var shift:=float(side)*.5
  for j in rows[0].size():
   var cycle:=fposmod(float(j)/60.+shift,1.)
   if cycle>=.015 and cycle<=.445:height_errors.append(absf(rows[0][j][off+1]-.1325))
   if j>0 and cycle>=.035 and cycle<=.445:speed_errors.append(absf((rows[0][j][off+2]-rows[0][j-1][off+2])*60.-1.652173913))
 _check(height_errors.size()>=50 and height_errors.max()<.003,"authored planted contact height within 3mm on flat reference")
 _check(speed_errors.size()>=40 and speed_errors.max()<.02,"authored planted stroke speed matches nominal contact speed")
 print("GAIT_RUNTIME_METRICS ",JSON.stringify({"run_samples":run_samples,"max_rate_error":rate_errors.max() if not rate_errors.is_empty() else 999,"attack_samples":attack_samples,"root_reset":root_reset_ok,"variant_max_error":max_variant_error,"samples":rows[0]}))
 await _reset();_world.queue_free();await process_frame
 print("ERASED_GAIT_RUNTIME_GATE ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
