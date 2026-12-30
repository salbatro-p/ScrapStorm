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
func hand(side:String)->Vector3:
 var p=g.player
 return p.hero_actor.to_local(p.cast_pose.palm(side=="R").global_position)
func aim(at:Vector3)->void:
 var d:Vector3=g.player.camera.global_position.direction_to(at)
 var yaw:=atan2(-d.x,-d.z);var pitch:=asin(clampf(d.y,-1.,1.))
 g.player.look(Vector2(-wrapf(yaw-g.player.yaw,-PI,PI)/.003,-(pitch-g.player.pitch)/.003))
func run()->void:
 g=Main.instantiate();root.add_child(g);await frames(4)
 g.campaign.graphics="performance";g._action("developer_stage",8)
 for i in 300:
  if g.state=="chapter":break
  await process_frame
 g._action("chapter_begin");await frames(6)
 g._action("camera","tpp");await frames(35)
 var p=g.player
 ck(p.cast_pose.valid() and p.avatar.visible and p.camera_mode=="tpp","actual TPP rig present")
 for e in get_nodes_in_group("enemy"):e.queue_free()
 await frames(3)
 g.set_physics_process(false)
 var e=g._spawn_enemy("patrol",Vector3(0,.05,25));e.max_health=200.;e.health=200.;e.set_physics_process(false)
 e.state=e.State.SEEK
 await frames(4);aim(e.global_position+Vector3.UP*.95);await frames(8)
 var old_r:=hand("R");var old_l:=hand("L")
 ck(old_r.y<1.15 and old_l.y<1.15,"natural rest hand positions")
 g.selected_power="arc";g.cooldowns.arc=0.;p.energy=100.;g._ability("arc")
 var arc_hp:float=e.health
 await frames(12)
 var ar:=hand("R");var al:=hand("L")
 print("ARC HANDS ",ar," ",al," hp=",arc_hp," stagger=",e._remaining)
 ck(ar.y>old_r.y+.12 and ar.z<old_r.z-.04 and ar.y>1.22 and ar.z<-.35,"strike primary hand raises toward target")
 ck(al.y<ar.y-.18,"ordinary discharge retains asymmetric support")
 ck(is_equal_approx(arc_hp,168.),"ordinary strike remains 32 damage")
 ck(e.state!=e.State.STAGGER,"ordinary low damage not special recoil")
 var arc_slots=g.fx.signal_vfx.slots
 # arc remains active and follows the actual palm while the model raises.
 var following:=false
 for slot in arc_slots:
  if slot.kind=="arc" and slot.has("follow"):
   following=true;ck(slot.node.global_position.distance_to(p.cast_visual_origin())<.07,"electrical burst follows actual moving wrist")
 ck(following,"electrical follow effect live")
 await frames(30)
 e.health=200.;e.state=e.State.SEEK;e._remaining=0.;g.cooldowns.plasma=0.;p.energy=100.;g.selected_power="plasma"
 g._ability("plasma")
 var plasma_hp:float=e.health
 await frames(13)
 var pr:=hand("R");var pl:=hand("L")
 print("PLASMA HANDS ",pr," ",pl," hp=",plasma_hp," stagger=",e._remaining," knockback=",e._knockback)
 ck(pr.y>old_r.y+.12 and pr.z<old_r.z-.04 and pr.y>1.22 and pr.z<-.35,"plasma main arm forward/up")
 ck(pl.y>old_l.y+.22 and pl.z<old_l.z-.18,"support arm braces plasma")
 ck(absf(pl.x-pr.x)>.15,"hands remain separated")
 ck(is_equal_approx(plasma_hp,126.),"plasma retains distinct 74 damage")
 ck(e.state==e.State.STAGGER and e._remaining>=.47,"plasma exact bounded response")
 ck(e._knockback.length()>1.5,"plasma different physical recoil")
 var beam:Node3D=g.fx.get_node_or_null("TrackedPlasmaCast")
 ck(beam!=null,"tracked plasma has separate effect root")
 if beam!=null:ck(beam.global_position.distance_to(p.cast_visual_origin())<.08,"plasma follows raised palm")
 aim(e.global_position+Vector3.UP*.95)
 var start:Vector3=p.global_position
 p.touch_move=Vector2(.9,0);await frames(12);p.touch_move=Vector2.ZERO
 ck(p.global_position.distance_to(start)>.2,"locomotion stays live during upper-body cast")
 await frames(55)
 ck(not p.cast_pose.active() and p.cast_pose.weight<=.001,"cast returns smoothly to base")
 ck(hand("R").y<1.2 and hand("L").y<1.2,"idle restored without stuck raised hands")
 for i in 6:
  p.animate_attack("plasma");await frames(12);await frames(60)
  ck(not p.cast_pose.active() and hand("R").y<1.2,"no accumulated rotation")
 g._action("camera","fpp");await frames(30);ck(p.first_person_gear.visible,"FPP form restored")
 g.queue_free();await frames(3)
 print("TPP_CAST_GATE ",c-f,"/",c)
 quit(1 if f else 0)
