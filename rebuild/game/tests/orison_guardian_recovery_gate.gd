extends "res://tests/orison_final_main_gate.gd"
## Isolated pose reproduction from the real failed autonomous campaign.
## Position setup below is a diagnostic fixture, NOT a campaign completion.
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await process_frame
 var data={"version":1,"chapter":21,"ending":"wait","afterlight_decision":"preserve","harbor_decision":"reserve","meridian_decision":"shelter","cinder_decision":"reserve_motion","foundry_decision":"keep_templates","upgrades":{},"scrap":325,"has_checkpoint":true,"graphics":"performance","difficulty":1,"camera":"fpp","language":"en"}
 check(game.campaign.restore(data),"isolated valid chapter22 checkpoint")
 game._start_chapter();await ticks(12);game.hud.action.emit("chapter_begin",null);await ticks(40)
 var boss:Node3D=game.active_boss
 check(is_instance_valid(boss) and boss.guarded,"guarded boss exists")
 # Actual ward release and ordinary movement first, no debug reward.
 check(await walk(Design.START),"walk to start")
 game.hud.action.emit("counterpart",null);await ticks(3)
 check(await walk(Design.CYAN),"record to cyan")
 for i in 380:
  if game.counterpart.state=="ready":break
  await ticks(1)
 game.hud.action.emit("counterpart",null);await ticks(3)
 check(await walk(Design.IVORY),"replay to ivory")
 for i in 380:
  if game.world.orison_system.door_shapes[0].disabled:break
  await ticks(1)
 check(game.world.orison_system.ward_released and not boss.guarded,"actual ward release")
 check(await walk(Vector3(0,.015,1.2)) and await walk(Vector3(0,.015,-4.5)),"physical gate crossing")
 var results:Array[Dictionary]=[]
 var cases:Array[Dictionary]=[]
 for wall_x:float in [-1.0,1.0]:
  for wall_z:float in [0.0,-6.0]:
   for orbit:float in [-1.0,1.0]:
    cases.append({"boss":Vector3(wall_x*3.094808,.023743,-5.210213+wall_z),"actor":Vector3(wall_x*8.2,.015,minf(-12.4+wall_z,-2.5)),"orbit":orbit})
 for row in cases:
  var side:float=row.orbit
  # Reproduce the logged corner + player beyond the cover. No health, reward,
  # difficulty, attack definition, collider or AI target manipulation.
  boss._enter_seek();boss._orbit_sign=side;boss.velocity=Vector3.ZERO
  boss.global_position=row.boss
  game.player.global_position=row.actor;game.player.velocity=Vector3.ZERO;game.player.touch_move=Vector2.ZERO
  await ticks(3)
  var start:Vector3=boss.global_position
  var start_health:float=game.player.health
  var occluded:bool=not boss._line_of_sight(game.player.global_position)
  check(occluded,"actual pillar blocks initial LOS side "+str(side))
  var moved:=0.0;var seconds:=-1.0;var max_displacement:=0.0;var recovery_before:int=boss.orison_recoveries
  var safe:=true
  for i in 720:
   var prev:Vector3=boss.global_position
   await physics_frame
   moved+=prev.distance_to(boss.global_position);max_displacement=maxf(max_displacement,start.distance_to(boss.global_position))
   var pos:Vector3=boss.global_position
   safe=safe and absf(pos.x)<11.9 and pos.z>-19.8 and pos.z<-.2 and pos.y>-.2 and pos.y<.45
   if boss._line_of_sight(game.player.global_position):
    seconds=float(i+1)/60.0;break
  check(seconds>=0.0 and max_displacement>=.6,"actual boss recovers LOS within 12s side "+str(side))
  check(game.player.health==start_health,"no damage before actual line of sight")
  check(safe,"physical arena and floor bounds")
  check(boss.orison_recoveries-recovery_before<=12,"bounded recovery decisions")
  results.append({"side":side,"recovery_count":boss.orison_recoveries-recovery_before,"seconds_to_los":seconds,"travel":moved,"max_displacement":max_displacement,"start":[start.x,start.y,start.z],"end":[boss.global_position.x,boss.global_position.y,boss.global_position.z],"state":boss.state,"velocity":boss.velocity.length()})
 print("ORISON_GUARDIAN_RECOVERY ",checks-fails.size(),"/",checks," results=",JSON.stringify(results)," failures=",JSON.stringify(fails))
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
