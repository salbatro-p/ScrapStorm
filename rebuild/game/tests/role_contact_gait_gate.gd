extends "res://tests/enemy_behavior_test.gd"
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 var report:Array=[]
 for role in ["rust","captain","silence","zero"]:
  await _reset(Vector3(0,0,-12));_player.set_meta("graphics_preset","quality")
  var e:=_enemy(role,Vector3(0,.015,4))
  var runs:=0;var attacks:=0;var neutral:=true;var error:=0.
  var nominal:float=Enemy.CONTACT_GAIT_SPEED[role]
  for i in 540:
   await physics_frame
   if e.state==Enemy.State.SEEK and String(e._animation_clip).to_lower().contains("striderun"):
    runs+=1
    error=maxf(error,absf(e._animation.speed_scale-e._loc_motion.length()/nominal))
   if e.state in [Enemy.State.WINDUP,Enemy.State.ACTIVE]:
    attacks+=1
    var rig=e._model.find_child(role+"Rig",true,false) as Node3D
    if rig:neutral=neutral and absf(rig.position.y)<.005
  _check(runs>=15,role+" actual pursuit uses role-specific contact gait")
  _check(error<.08,role+" playback calibrated against actual movement")
  _check(attacks>0 and neutral,role+" locked attack restores original root")
  var rows:Array=[]
  var rest:Array=[]
  for prefix in ["","mobile/","lod1/"]:
   var p="res://assets/characters/"+prefix+role+".glb"
   var model=(load(p) as PackedScene).instantiate() as Node3D;_world.add_child(model)
   var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
   var rig=model.find_child(role+"Rig",true,false) as Node3D
   var pl=model.find_child("Foot_L",true,false) as Node3D;var pr=model.find_child("Foot_R",true,false) as Node3D
   _check(ap.has_animation("StrideRun"),role+" clip imports "+prefix)
   ap.play("Idle",0);ap.advance(0);await process_frame
   if prefix=="":rest=[model.to_local(pl.global_position).y,model.to_local(pr.global_position).y]
   ap.play("StrideRun",0);ap.advance(0);ap.speed_scale=0.
   var samples:Array=[]
   for j in 61:
    ap.seek(float(j)/60.,true);ap.advance(0);await process_frame
    var a=model.to_local(pl.global_position);var b=model.to_local(pr.global_position)
    samples.append([a.x,a.y,a.z,b.x,b.y,b.z,rig.position.y])
   rows.append(samples)
   ap.play("Attack",0);ap.advance(0);await process_frame
   _check(absf(rig.position.y)<.005,role+" original attack root "+prefix)
   ap.play("Idle",0);ap.advance(0);await process_frame
   _check(absf(rig.position.y)<.005,role+" original idle root "+prefix)
   model.queue_free();await process_frame
  var max_variant_error:=0.
  for i in range(1,rows.size()):
   for j in rows[0].size():
    for k in rows[0][j].size():max_variant_error=maxf(max_variant_error,absf(rows[0][j][k]-rows[i][j][k]))
  _check(max_variant_error<.002,role+" near/mobile/LOD poses identical")
  var stance:float={"rust":.60,"captain":.57,"silence":.59,"zero":.49}[role]
  var height_errors:Array[float]=[]
  var speed_errors:Array[float]=[]
  for side in 2:
   var off:=side*3;var shift:=float(side)*.5
   for j in rows[0].size():
    var cycle:=fposmod(float(j)/60.+shift,1.)
    if cycle>=.035 and cycle<=stance-.035:height_errors.append(absf(rows[0][j][off+1]-rest[side]))
    if j>0 and cycle>=.052 and cycle<=stance-.035:speed_errors.append(absf((rows[0][j][off+2]-rows[0][j-1][off+2])*60.-nominal))
  _check(height_errors.size()>=45 and height_errors.max()<.008,role+" flat contact height error under 8mm")
  _check(speed_errors.size()>=40 and speed_errors.max()<.045,role+" planted contact stroke speed calibrated")
  report.append({"role":role,"run_samples":runs,"attack_samples":attacks,"rate_error":error,"variant_error":max_variant_error,"contact_height_error":height_errors.max(),"contact_speed_error":speed_errors.max(),"root_range":[rows[0].map(func(row):return row[6]).min(),rows[0].map(func(row):return row[6]).max()]})
 print("ROLE_GAIT_METRICS ",JSON.stringify(report))
 await _reset();_world.queue_free();await process_frame;OS.delay_msec(400);await process_frame
 print("ROLE_GAIT_GATE ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
