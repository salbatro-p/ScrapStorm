extends SceneTree
const Main=preload("res://main.tscn")
var g
var c:=0
var f:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,n:String)->void:
 c+=1
 if not ok:f+=1
 print("CHECK ","PASS " if ok else "FAIL ",n)
func frames(n:int)->void:
 for i in n:await physics_frame
func hand(right:bool)->Vector3:
 return g.player.hero_actor.to_local(g.player.cast_pose.palm(right).global_position)
func aim(at:Vector3)->void:
 var p=g.player
 var d:Vector3=p.camera.global_position.direction_to(at)
 p.look(Vector2(-wrapf(atan2(-d.x,-d.z)-p.yaw,-PI,PI)/(.003*p.look_multiplier),-(asin(clampf(d.y,-1.,1.))-p.pitch)/(.003*p.look_multiplier)))
func voices(family:String)->bool:
 for voice in g.fx.audio_voices:
  if voice.family==family and voice.node.playing:return true
 return false
func expected_target()->Node3D:
 var p=g.player
 var o:Vector3=p.camera.global_position
 var d:Vector3=-p.camera.global_transform.basis.z.normalized()
 var h:Dictionary=g._ray(o,o+d*38.)
 var end:Vector3=h.get("position",o+d*38.)
 var start:Vector3=p.global_position+Vector3.UP*1.28+p.global_transform.basis.x*.36
 var direct:Dictionary=g._ray(start,end+start.direction_to(end)*.15)
 if not direct.is_empty():h=direct
 return h.get("collider") as Node3D
func shot(id:String,e:Node3D)->Dictionary:
 var p=g.player;var a:=hand(true);var b:=hand(false);var hp:float=e.health;var frame:=Engine.get_physics_frames();var expected_hit:=expected_target()==e
 g.cooldowns[id]=0.;p.energy=100.;g.hud._dispatch("attack",null)
 var ar:=hand(true);var al:=hand(false)
 var fore:Vector3=p.cast_pose.palm(true).global_position-(p.cast_pose.joints["Arm_R"] as Node3D).global_position
 fore.y=0
 var aim_dir:Vector3=-p.camera.global_basis.z;aim_dir.y=0
 var aim_alignment:=fore.normalized().dot(aim_dir.normalized())
 var data:={"id":id,"before_r":str(a),"before_l":str(b),"contact_r":str(ar),"contact_l":str(al),"right_jump":a.distance_to(ar),"left_jump":b.distance_to(al),"same_tick":Engine.get_physics_frames()==frame,"damage":hp-e.health,"expected_hit":expected_hit,"arm_alignment":aim_alignment,"voice":voices(id),"impact":voices("impact")}
 var max_step:=0.0;var max_y:=ar.y;var max_l:=al.y;var min_z:=ar.z;var prev:=ar;var prev_l:=al;var max_left_step:=0.0
 for i in 12:
  await frames(1)
  var rr:=hand(true);var ll:=hand(false)
  max_step=maxf(max_step,prev.distance_to(rr));max_left_step=maxf(max_left_step,prev_l.distance_to(ll));prev=rr;prev_l=ll
  max_y=maxf(max_y,rr.y);max_l=maxf(max_l,ll.y);min_z=minf(min_z,rr.z)
 data["peak_y"]=max_y;data["peak_left_y"]=max_l;data["peak_forward_z"]=min_z;data["max_follow_step"]=max_step;data["max_left_follow_step"]=max_left_step
 print("V83_MOTION ",JSON.stringify(data))
 return data
func run()->void:
 g=Main.instantiate();root.add_child(g);await frames(4)
 g.campaign.graphics="performance";g._action("developer_stage",8)
 for i in 300:
  if g.state=="chapter":break
  await process_frame
 g._action("chapter_begin");await frames(6)
 g._action("camera","tpp");await frames(35)
 for e in get_nodes_in_group("enemy"):e.queue_free()
 await frames(3)
 var e=g._spawn_enemy("patrol",Vector3(0,.05,25));e.max_health=200.;e.health=200.;e.set_physics_process(false);e.state=e.State.SEEK
 await frames(5);aim(e.global_position+Vector3.UP*.95);await frames(18)
 var p=g.player
 ck(p.cast_pose.valid() and p.camera_mode=="tpp" and p.cast_pose.ready_weight>.60,"native ready stance gradually established")
 var ready:=hand(true);var left:=hand(false)
 ck(ready.y>left.y+.10 and ready.z<left.z-.08,"arc stance asymmetric")
 var q:Dictionary=await shot("arc",e)
 ck(q.same_tick and is_equal_approx(q.damage,32.) and q.voice and q.impact,"Strike damage and both voices remain same input frame")
 ck(q.right_jump<.22 and q.max_follow_step<.11,"Strike contact and subsequent displacement bounded")
 ck(q.peak_y>1.22 and q.peak_forward_z<-.35 and q.peak_y>q.peak_left_y+.18,"Strike still reaches asymmetric forward pose")
 await frames(35)
 ck(not p.cast_pose.active() and p.cast_pose.weight<=.001 and hand(true).distance_to(ready)<.055,"returns to prepared stance with no drift")
 # The real power carousel visits pulse, shield, slow and plasma; no direct property mutation.
 for i in 4:
  g.hud._dispatch("power_next",null);await frames(34)
 ck(g.selected_power=="plasma" and p.equipped_module=="plasma" and p.module_switch_left<=.001,"public carousel completes real plasma module transition")
 ck(p.cast_pose.ready_support>.60 and hand(false).y>left.y+.12,"support starts preparing before plasma input")
 e.health=200.;e.state=e.State.SEEK;e._remaining=0.;aim(e.global_position+Vector3.UP*.95);await frames(10)
 q=await shot("plasma",e)
 ck(q.same_tick and is_equal_approx(q.damage,74.) and q.voice and q.impact,"Plasma original damage and audio same input frame")
 ck(q.right_jump<.22 and q.left_jump<.22 and q.max_follow_step<.11 and q.max_left_follow_step<.11,"Plasma both hands contact and settle bounded")
 ck(q.peak_y>1.22 and q.peak_left_y>1.18 and q.peak_forward_z<-.35,"Plasma still distinct braced shape")
 ck(e.state==e.State.STAGGER and e._knockback.length()>1.5,"plasma retains unique NPC reaction")
 var beam:Node3D=g.fx.get_node_or_null("TrackedPlasmaCast")
 ck(is_instance_valid(beam) and beam.global_position.distance_to(p.cast_visual_origin())<.08,"core follows palm, no detached origin")
 if is_instance_valid(beam):
  ck(beam.get_children().any(func(x):return x is MeshInstance3D and x.material_override is ShaderMaterial),"real compression shell material")
 g._action("camera","fpp");await frames(30);ck(p.first_person_gear.visible,"camera switch stays live")
 g._action("camera","tpp");await frames(35);ck(p.avatar.visible and not p.cast_pose.active(),"return TPP with no stale cast")
 var start:Vector3=p.global_position
 p.touch_move=Vector2(.8,0);await frames(18)
 ck(p.global_position.distance_to(start)>.5 and p.cast_pose.ready_weight<.60,"moving lowers preparation without freezing movement")
 e.health=200.;e.state=e.State.SEEK;e._remaining=0.
 for i in 5:aim(e.global_position+Vector3.UP*.95);await frames(1)
 q=await shot("plasma",e)
 ck(q.same_tick and q.voice and is_equal_approx(q.damage,74. if q.expected_hit else 0.) and q.right_jump<.32 and q.left_jump<.32,"moving discharge respects real hit/miss ray with bounded both palms")
 p.touch_move=Vector2.ZERO;await frames(45)
 p.touch_move=Vector2(.8,0);g.hud._dispatch("sprint",null);await frames(16)
 ck(p.cast_pose.ready_weight<.43,"sprint lowers preparation further")
 e.health=200.;e.state=e.State.SEEK;e._remaining=0.
 for i in 5:aim(e.global_position+Vector3.UP*.95);await frames(1)
 q=await shot("plasma",e)
 ck(q.same_tick and q.voice and is_equal_approx(q.damage,74. if q.expected_hit else 0.) and q.right_jump<.40 and q.left_jump<.40,"sprint discharge respects real hit/miss ray with bounded arms")
 p.touch_move=Vector2.ZERO;g.sprint_left=0.;await frames(45)
 ck(p.cast_pose.ready_weight>.60,"stationary preparation restored")
 # Empty air miss remains immediate and cannot invent an enemy hit.
 e.health=200.;aim(p.camera.global_position+Vector3(25,8,0));await frames(10)
 g.cooldowns.plasma=0.;p.energy=100.;g.hud._dispatch("attack",null)
 ck(is_equal_approx(e.health,200.),"real empty-air miss no false damage")
 await frames(45)
 e.queue_free();await frames(4)
 e=g._spawn_enemy("silence",Vector3(0,.05,25));e.max_health=200.;e.health=200.;e.set_physics_process(false);e.state=e.State.SEEK
 await frames(5)
 for i in 4:aim(e.global_position+Vector3.UP*1.5);await frames(5)
 g.cooldowns.plasma=0.;p.energy=100.;g.hud._dispatch("attack",null)
 ck(e.guarded and e.health<200. and e.health>126. and voices("guard") and e._knockback.length()<1.5,"guard rule and audio still authoritative")
 print("READY_CAST_GATE ",c-f,"/",c)
 g.queue_free();await frames(3);quit(1 if f else 0)
