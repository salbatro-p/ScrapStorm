extends Node
const Main=preload("res://main.tscn")
var game
func frames(n:int)->void:
 for i in n:await get_tree().physics_frame
func capture(name:String)->void:
 await RenderingServer.frame_post_draw
 var image:=get_viewport().get_texture().get_image()
 var b64:=Marshalls.raw_to_base64(image.save_png_to_buffer())
 for i in range(ceili(float(b64.length())/18000.0)):
  print("LAMP_PNG ",name," ",i," ",b64.substr(i*18000,18000))
 print("LAMP_CAPTURE ",name," ",image.get_width(),"x",image.get_height())
func aim(at:Vector3)->void:
 var d:Vector3=game.player.camera.global_position.direction_to(at)
 var yaw:=atan2(-d.x,-d.z);var pitch:=asin(clampf(d.y,-1.,1.))
 game.player.look(Vector2(-wrapf(yaw-game.player.yaw,-PI,PI)/.003,-(pitch-game.player.pitch)/.003))
func _ready()->void:
 process_mode=Node.PROCESS_MODE_ALWAYS
 game=Main.instantiate();add_child(game);game.process_mode=Node.PROCESS_MODE_PAUSABLE;await frames(4)
 game.campaign.graphics="performance";game._action("developer_stage",8)
 for i in 600:
  if game.state=="chapter":break
  await get_tree().process_frame
 game._action("chapter_begin");await frames(6)
 game._action("camera","tpp");await frames(35)
 for e in get_tree().get_nodes_in_group("enemy"):e.queue_free()
 await frames(3);game.set_physics_process(false)
 var e=game._spawn_enemy("patrol",Vector3(0,.05,21));e.max_health=200.;e.health=200.;e.set_physics_process(false);e.state=e.State.SEEK
 await frames(4);aim(e.global_position+Vector3.UP*.95);await frames(8)
 get_viewport().scaling_3d_scale=1.
 game.hud.visible=true
 get_tree().paused=true;await capture("tpp_idle");get_tree().paused=false
 for power in ["arc","plasma"]:
  if power=="plasma":
   game.player.begin_module_switch("plasma")
   await frames(35)
  get_tree().paused=true
  await capture("prepared_"+power)
  get_tree().paused=false
  e.health=200.;e.state=e.State.SEEK;e._remaining=0.;game.cooldowns[power]=0.;game.player.energy=100.;game.selected_power=power
  game.hud._dispatch("attack",null);game._refresh_hud()
  get_tree().paused=true
  print("CAST_FIXTURE ",power," immediate_weight=",game.player.cast_pose.weight," physics_tick=",Engine.get_physics_frames())
  await capture("contact_"+power)
  print("CAST_FIXTURE ",power," captured_weight=",game.player.cast_pose.weight," physics_tick=",Engine.get_physics_frames())
  get_tree().paused=false
  await frames(3)
  get_tree().paused=true
  await capture("early_"+power)
  get_tree().paused=false
  await frames(7)
  get_tree().paused=true
  await capture("tpp_"+power)
  # Independent inspection camera: no change to game aim or hit.
  var cam:=Camera3D.new();add_child(cam);cam.global_position=game.player.global_position+Vector3(-3.9,2.2,0.7);cam.look_at(game.player.global_position+Vector3(0,1.0,-1.4));cam.fov=54.;cam.current=true;game.hud.visible=false
  await capture("side_"+power)
  cam.queue_free();game.player.camera.current=true;game.hud.visible=true;get_tree().paused=false;await frames(55)
 get_tree().paused=true;await capture("recovered");get_tree().paused=false
 # Controlled moving TPP witness with the original physical aim/attack path.
 game.player.touch_move=Vector2(.8,0)
 for i in 20:
  aim(e.global_position+Vector3.UP*.95);await frames(1)
 get_tree().paused=true;await capture("moving_prepared");get_tree().paused=false
 e.health=200.;e.state=e.State.SEEK;e._remaining=0.;game.cooldowns.plasma=0.;game.player.energy=100.
 game.hud._dispatch("attack",null);game._refresh_hud()
 get_tree().paused=true;await capture("moving_contact")
 var inspect:=Camera3D.new();add_child(inspect);inspect.global_position=game.player.global_position+Vector3(-3.9,2.2,.7);inspect.look_at(game.player.global_position+Vector3(0,1.,-1.4));inspect.fov=54.;inspect.current=true;game.hud.visible=false
 await capture("moving_side_contact")
 print("LAMP_VISUAL_DONE 15")
