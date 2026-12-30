extends Node
## Controlled visual witness with actual Main, original enemy assets and HUD.
## Positions of two of the real chapter enemies are fixed for repeatable A/B;
## no claim of an ordinary full playthrough.
const Main=preload("res://main.tscn")
var game
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func capture(name:String)->void:
 await frames(4)
 var image:=get_viewport().get_texture().get_image()
 if image==null or image.is_empty():push_error("No actual framebuffer "+name);return
 var b64:=Marshalls.raw_to_base64(image.save_png_to_buffer())
 for i in range(ceili(float(b64.length())/18000.0)):
  print("LAMP_PNG ",name," ",i," ",b64.substr(i*18000,18000))
 print("LAMP_CAPTURE ",name," ",image.get_width(),"x",image.get_height())
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.graphics="performance";game._action("developer_stage",5)
 for i in 600:
  if game.state=="chapter":break
  await get_tree().process_frame
 game._action("chapter_begin");await frames(4)
 if game.state!="play" or game.lamp_on or not game.deep_blackout.visible:push_error("Chapter must start black");return
 game.set_physics_process(false)
 var actors:Array=[]
 for e in get_tree().get_nodes_in_group("enemy"):
  if not game.live.is_ancestor_of(e):continue
  e.set_physics_process(false);e.set_process(false)
  if is_instance_valid(e._animation):e._animation.pause()
  actors.append(e)
 if actors.size()<2:push_error("No actual opponents");return
 # Maintain exact two physical actors, stable area in front of spawn at z32.
 actors[0].global_position=Vector3(0,.1,25)
 actors[1].global_position=Vector3(4,.1,21)
 for e in actors.slice(0,2):
  e.look_at(Vector3(game.player.global_position.x,.1,game.player.global_position.z),Vector3.UP)
 get_viewport().scaling_3d_scale=.6
 game.hud.visible=true;await capture("blackout_fpp_hud")
 game.hud.visible=false;await capture("blackout_fpp_scene")
 game.hud.visible=true;game._action("lamp");await capture("lamp_on_fpp_hud")
 game.hud.visible=false;await capture("lamp_on_fpp_scene")
 game.hud.visible=true
 game._action("camera","tpp")
 for i in range(30):await get_tree().physics_frame
 await frames(4)
 game._action("lamp");await capture("blackout_tpp_hud")
 game.hud.visible=false;await capture("blackout_tpp_scene")
 game.hud.visible=true;game._action("lamp");await capture("lamp_on_tpp_hud")
 game.hud.visible=false;await capture("lamp_on_tpp_scene")
 game.hud.visible=true;game._action("lamp")
 print("LAMP_VISUAL_DONE 8")
