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
func _ready()->void:
 process_mode=Node.PROCESS_MODE_ALWAYS
 game=Main.instantiate();game.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(game);await frames(4)
 game.campaign.graphics="quality";game._action("developer_stage",8)
 for i in 600:
  if game.state=="chapter":break
  await get_tree().process_frame
 game._action("chapter_begin");await frames(12)
 for e in get_tree().get_nodes_in_group("enemy"):e.queue_free()
 await frames(6);game.set_physics_process(false);get_viewport().scaling_3d_scale=1.
 game._action("camera","tpp");await frames(35)
 get_tree().paused=true;await capture("tpp_idle");get_tree().paused=false
 var p=game.player;var cam:=Camera3D.new();add_child(cam);cam.fov=48.;cam.near=.05
 var origin:Vector3=p.global_position;var forward:Vector3=-p.avatar.global_basis.z;var right:Vector3=p.avatar.global_basis.x
 game.hud.visible=false;cam.global_position=origin+forward*2.8+right*.65+Vector3(0,1.24,0);cam.look_at(origin+Vector3(0,1.,0));cam.current=true
 get_tree().paused=true;await capture("inspection_front");get_tree().paused=false
 cam.global_position=origin-forward*2.8+right*.65+Vector3(0,1.24,0);cam.look_at(origin+Vector3(0,1.,0))
 get_tree().paused=true;await capture("inspection_rear");get_tree().paused=false
 cam.queue_free();p.camera.current=true;game.hud.visible=true
 p.touch_move=Vector2(.8,0);await frames(20)
 get_tree().paused=true;await capture("tpp_moving");get_tree().paused=false
 p.touch_move=Vector2.ZERO;await frames(12)
 game.selected_power="arc";game.cooldowns.arc=0.;p.energy=100.;game.hud._dispatch("attack",null);game._refresh_hud()
 get_tree().paused=true;await capture("tpp_contact");get_tree().paused=false;await frames(55)
 game._action("camera","fpp");await frames(35)
 get_tree().paused=true;await capture("fpp_idle");get_tree().paused=false
 game.selected_power="arc";game.cooldowns.arc=0.;p.energy=100.;game.hud._dispatch("attack",null);game._refresh_hud()
 get_tree().paused=true;await capture("fpp_contact")
 print("LAMP_VISUAL_DONE 7")
