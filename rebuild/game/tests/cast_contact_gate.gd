extends SceneTree
const Main=preload("res://main.tscn")
var g
var passed:=0
var total:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,name:String)->void:
 total+=1
 if ok:passed+=1
 print("CHECK ","PASS " if ok else "FAIL ",name)
func frames(n:int)->void:
 for i in n:await physics_frame
func hand(right:bool)->Vector3:
 return g.player.hero_actor.to_local(g.player.cast_pose.palm(right).global_position)
func aim(at:Vector3)->void:
 var d:Vector3=g.player.camera.global_position.direction_to(at)
 g.player.look(Vector2(-wrapf(atan2(-d.x,-d.z)-g.player.yaw,-PI,PI)/(.003*g.player.look_multiplier),-(asin(clampf(d.y,-1.,1.))-g.player.pitch)/(.003*g.player.look_multiplier)))
func prepare(id:String)->void:
 g.selected_power=id;g.cooldowns[id]=0.;g.player.energy=100.;g.power_switch_left=0.
func voice(family:String)->bool:
 for v in g.fx.audio_voices:
  if v.family==family and v.node.playing:return true
 return false
func fire(id:String)->void:
 prepare(id)
 g.hud._dispatch("attack",null)
func run()->void:
 g=Main.instantiate();root.add_child(g);await frames(4)
 g.campaign.graphics="performance";g._action("developer_stage",8)
 for i in 300:
  if g.state=="chapter":break
  await process_frame
 g._action("chapter_begin");await frames(6)
 g._action("camera","tpp");await frames(35)
 ck(g.state=="play" and g.player.camera_mode=="tpp","public developer stage and TPP entry")
 for e in get_nodes_in_group("enemy"):e.queue_free()
 await frames(3)
 var e=g._spawn_enemy("patrol",Vector3(0,.05,25));e.max_health=200.;e.health=200.
 e.state=e.State.SEEK;await frames(10)
 var begin:Vector3=e.global_position
 await frames(15)
 var moved:float=e.global_position.distance_to(begin)
 ck(moved>.01,"real NPC moves before discharge")
 for i in 3:
  aim(e.global_position+Vector3.UP*.95);await frames(2)
 g.set_physics_process(false);g.qa_telemetry=true
 var rest:=hand(true);var before:float=e.health
 fire("arc")
 var lead:=hand(true)
 print("CAST_WITNESS arc rest=",rest," immediate=",lead," weight=",g.player.cast_pose.weight)
 ck(g.player.cast_pose.weight>=.4 and lead.y>rest.y+.04 and lead.distance_to(rest)<.22,"contact moves from prepared stance without discontinuous wrist jump")
 ck(absf(e.health-(before-32.))<.001,"instant original hit damage")
 ck(voice("arc") and voice("impact"),"real source and contact voices active")
 ck(e.state!=e.State.STAGGER,"short strike no special stagger")
 var found:=false
 for slot in g.fx.signal_vfx.slots:
  if slot.kind=="arc" and slot.has("follow"):
   found=true;ck(slot.node.global_position.distance_to(g.player.cast_visual_origin())<.07,"immediate branched emitter palm attachment")
 ck(found,"branched effect present on input return")
 var after_shot:Vector3=e.global_position
 await frames(5)
 ck(e.global_position.distance_to(after_shot)>.01,"NPC stays moving during live discharge")
 e.set_physics_process(false)
 await frames(35)
 e.health=200.;e.state=e.State.SEEK;e._remaining=0.
 aim(e.global_position+Vector3.UP*.95);g.player.begin_module_switch("plasma");await frames(35)
 fire("plasma")
 print("CAST_WITNESS plasma right=",hand(true)," left=",hand(false)," weight=",g.player.cast_pose.weight)
 ck(g.player.cast_pose.weight>=.4 and hand(false).y>1.13 and g.player.cast_pose.ready_support>.60,"plasma two-arm contact on input return")
 ck(is_equal_approx(e.health,126.),"plasma original instantaneous damage")
 ck(e.state==e.State.STAGGER and e._knockback.length()>1.5,"plasma contact reaction independent of Strike")
 var beam=g.fx.get_node_or_null("TrackedPlasmaCast")
 ck(is_instance_valid(beam) and beam.global_position.distance_to(g.player.cast_visual_origin())<.08,"concentrated effect already attached")
 ck(voice("plasma") and voice("impact"),"plasma and contact audio voices active")
 g._action("camera","fpp");await frames(10)
 ck(g.player.camera_mode=="fpp" and g.player.cast_pose.active(),"ongoing cast survives camera switch")
 await frames(35)
 g._action("camera","tpp");await frames(35)
 ck(g.player.avatar.visible and hand(true).y<1.2,"smooth camera return, contact layer recovers")
 # Deliberately miss toward a direction clear of the enemy.
 e.health=200.;e.state=e.State.SEEK
 aim(g.player.camera.global_position+Vector3(25,8,0));await frames(5);fire("arc")
 ck(is_equal_approx(e.health,200.),"miss leaves enemy untouched")
 await frames(40)
 var count_before:int=g.fx.fx_count
 fire("plasma")
 ck(is_equal_approx(e.health,200.) and g.fx.fx_count==count_before+1,"plasma empty-air miss only emits the beam, no false impact")
 await frames(45)
 # Same aim azimuth down to the real floor, not a fake hit target.
 for i in 4:
  aim(g.player.global_position+Vector3(5,-.5,0));await frames(5)
 count_before=g.fx.fx_count
 fire("plasma")
 ck(g.fx.fx_count==count_before+4 and is_equal_approx(e.health,200.),"plasma solid world contact gives two pops and one ring without enemy damage")
 await frames(45)
 e.queue_free();await frames(4)
 e=g._spawn_enemy("silence",Vector3(0,.05,25));e.max_health=200.;e.health=200.;e.set_physics_process(false);e.state=e.State.SEEK
 await frames(5)
 for i in 5:
  aim(e.global_position+Vector3.UP*1.5);await frames(5)
 fire("plasma")
 ck(e.guarded and e.health<200. and e.health>126.,"guard preserves original reduced damage")
 ck(voice("guard"),"guard sound actual voice")
 ck(e._knockback.length()<1.5,"guard does not get special unguarded recoil")
 print("CAST_CONTACT_GATE ",passed,"/",total)
 g.queue_free();await frames(3);quit(0 if passed==total else 1)
