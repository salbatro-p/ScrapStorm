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
 game._action("chapter_begin");await frames(8)
 for e in get_tree().get_nodes_in_group("enemy"):e.queue_free()
 await frames(3);game.set_physics_process(false)
 get_viewport().scaling_3d_scale=1.
 game.hud.visible=true
 # Matched stationary QA cameras at accessible points, not a route completion.
 for profile in ["performance","quality"]:
  game.campaign.graphics=profile;game.world.set_graphics_profile(profile);await frames(5)
  for point in [Vector3(0,.15,25),Vector3(7,.15,0)]:
   game.player.global_position=point;game.player.velocity=Vector3.ZERO
   game._action("camera","fpp");await frames(35);aim(Vector3(0,3,-34));await frames(8)
   get_tree().paused=true;await capture(profile+"_fpp_"+str(int(point.z)));get_tree().paused=false
   game._action("camera","tpp");await frames(35);aim(Vector3(0,3,-34));await frames(8)
   get_tree().paused=true;await capture(profile+"_tpp_"+str(int(point.z)));get_tree().paused=false
 print("LAMP_VISUAL_DONE 8")
