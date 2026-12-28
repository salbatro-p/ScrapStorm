extends "res://tests/enemy_behavior_test.gd"
## Genuine production enemy body in controlled collision fixtures, no route
## correction, HP changes or direct movement after initial diagnostic pose.
func _run()->void:
 _world=Node3D.new();root.add_child(_world);_player=MockPlayer.new();_world.add_child(_player)
 var rows:Array[Dictionary]=[]
 for kind in ["gyrekeeper"]:
  var radius:float=Catalog.get_profile(kind).radius
  for geometry in ["pillar"]:
   for trial:int in 16:
    var orbit:float=-1. if trial%2==0 else 1.
    var start:Vector3
    if geometry=="pillar":
     await _reset(Vector3(-6,0,-6))
     _static_box(Vector3(0,3,0),Vector3(3,6,3))
     start=Vector3(1.5+radius+.04,.015,1.5+radius+.04)
    elif geometry=="inside_corner":
     await _reset(Vector3(-5,0,5))
     _static_box(Vector3(0,3,-2),Vector3(.4,6,6))
     _static_box(Vector3(2,3,0),Vector3(4,6,.4))
     start=Vector3(radius+.27,.015,-radius-.27)
    else:
     await _reset(Vector3(-5,0,4))
     _static_box(Vector3(0,3,0),Vector3(.4,6,10))
     _static_box(Vector3(2.5,3,2),Vector3(5,6,.4))
     start=Vector3(radius+.27,.015,2-radius-.27)
    var e:=_enemy(kind,start)
    e._orbit_sign=orbit
    await _ticks(3)
    var initial:=e.global_position
    var blocked:=not e._line_of_sight(_player.global_position)
    var elapsed:=-1.0;var travel:=0.;var max_displace:=0.;var stalled:=0;var max_stall:=0;var safe:=true
    var pre_damage:=_player.damage
    var min_y:=initial.y;var max_y:=initial.y
    for i in 720:
     var prev:=e.global_position
     await physics_frame
     var step:=e.global_position-prev;step.y=0.0
     travel+=step.length();max_displace=maxf(max_displace,Vector2(e.global_position.x-initial.x,e.global_position.z-initial.z).length())
     if e.state==Enemy.State.SEEK and step.length()<.002:stalled+=1
     else:stalled=0
     max_stall=maxi(max_stall,stalled)
     min_y=minf(min_y,e.global_position.y);max_y=maxf(max_y,e.global_position.y)
     safe=safe and e.global_position.y>-.15 and e.global_position.y<.45 and absf(e.global_position.x)<30 and absf(e.global_position.z)<30
     if e.global_position.y<-.12:
      var normals=[]
      for c in e.get_slide_collision_count():
       var hit=e.get_slide_collision(c);normals.append([str(hit.get_normal()),str(hit.get_position()),str(hit.get_travel()),str(hit.get_remainder())])
      print("DIP ",JSON.stringify({"trial":trial,"step":i,"prev":str(prev),"pos":str(e.global_position),"vel":str(e.velocity),"floor":e.is_on_floor(),"normal":str(e.get_floor_normal()),"collisions":normals}))
     if e._line_of_sight(_player.global_position):
      elapsed=float(i+1)/60.;break
    rows.append({"trial":trial,"min_y":min_y,"max_y":max_y,"searches":e.corner_searches,"sweeps":e.corner_sweeps,"role":kind,"fixture":geometry,"orbit":orbit,"initial_occluded":blocked,"seconds_to_los":elapsed,"travel_m":travel,"max_displacement":max_displace,"max_stall_ticks":max_stall,"no_damage_through_cover":_player.damage==pre_damage,"in_floor_bounds":safe,"end":str(e.global_position)})
    print("CORNER_CASE ",JSON.stringify(rows.back()))
 await _reset()
 _world.queue_free();await process_frame;OS.delay_msec(600);await process_frame
 for r in rows:
  _check(r.seconds_to_los>=0 and r.in_floor_bounds and r.no_damage_through_cover and r.searches==0,"repeat wide-body pillar "+str(r.trial))
 print("ENEMY_CORNER_PROBE ",JSON.stringify(rows))
 print("GYRE_PILLAR_REPEAT_GATE ",_checks-_fails.size(),"/",_checks," failures=",_fails)
 quit(0 if _fails.is_empty() else 1)
