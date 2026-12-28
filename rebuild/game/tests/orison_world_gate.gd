extends SceneTree
const World=preload("res://world/world.gd")
const Player=preload("res://gameplay/player.gd")
const Power=preload("res://gameplay/counterpart.gd")
const Ghost=preload("res://gameplay/counterpart_visual.gd")
const Receiver=preload("res://world/orison_receivers.gd")
var checks:=0;var fails:Array[String]=[];var world:Node3D
func _initialize()->void:call_deferred("run")
func check(ok:bool,l:String)->void:checks+=1;print("CHECK ","PASS " if ok else "FAIL ",l);if not ok:fails.append(l)
func run()->void:
 world=World.new();root.add_child(world)
 for profile in ["balanced","performance","quality"]:
  world.graphics_profile=profile;var data:Dictionary=world.build_sector(10);await physics_frame
  check(data.sector_name=="Orison Array" and data.sector_code=="OA–11" and data.objective_positions.size()==5 and data.enemy_positions.size()==3,"new actual world anchors "+profile)
  check(is_instance_valid(world.orison_system) and world.orison_system.door_shapes.size()==3,"physical paired station "+profile)
  check(world.orison_system.door_shapes.all(func(s):return not s.disabled),"initial sealed state "+profile)
  check(world.build_report.render_batches>0 and world.build_report.colliders>0,"reported actual colliders and batches "+profile)
  world.set_graphics_profile("performance");check(world._profile_applied=="performance","profile safe "+profile)
  world.set_graphics_profile("quality");check(world._profile_applied=="quality","profile restore "+profile)
  var old=world.orison_system
  var prior:Dictionary=world.build_sector(9);await process_frame
  check(prior.sector_name=="Iteration Foundry" and not is_instance_valid(old) and world.orison_system==null,"clean old sector transition "+profile)
 print("ORISON_WORLD ",checks-fails.size(),"/",checks," failures=",JSON.stringify(fails));world.queue_free();await process_frame;quit(1 if fails else 0)
