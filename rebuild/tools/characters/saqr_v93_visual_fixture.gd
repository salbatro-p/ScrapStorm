extends Node
const Main=preload("res://main.tscn")
var game
func frames(n:int):
 for i in n:await get_tree().physics_frame
func capture(label:String):
 await RenderingServer.frame_post_draw
 var image=get_viewport().get_texture().get_image()
 var b64=Marshalls.raw_to_base64(image.save_png_to_buffer())
 for i in range(ceili(float(b64.length())/18000.0)):
  print("LAMP_PNG ",label," ",i," ",b64.substr(i*18000,18000))
 print("LAMP_CAPTURE ",label," ",image.get_width(),"x",image.get_height())
func snap(label:String):
 get_tree().paused=true;await capture(label);get_tree().paused=false
func _ready():
 process_mode=Node.PROCESS_MODE_ALWAYS
 game=Main.instantiate();game.process_mode=Node.PROCESS_MODE_PAUSABLE;add_child(game);await frames(4)
 game.campaign.graphics="quality";game._action("developer_stage",8)
 for i in 600:
  if game.state=="chapter":break
  await get_tree().process_frame
 game._action("chapter_begin");await frames(12)
 # Isolated reproducible visual fixture only; NPC combat is covered by
 # separate unmodified gameplay test gates. Remove actors for matched frames.
 for e in get_tree().get_nodes_in_group("enemy"):e.queue_free()
 await frames(6);game.set_physics_process(false);get_viewport().scaling_3d_scale=1.
 var p=game.player
 game._action("camera","fpp");await frames(35);await snap("fpp_idle")
 game.selected_power="plasma";game.cooldowns["plasma"]=0.;p.energy=100.;game.hud._dispatch("attack",null);game._refresh_hud();await frames(10)
 print("V93_REAL ",JSON.stringify({"power":"plasma","clip":str(p.gear_animation.current_animation),"support":p.support_gear.visible}));await snap("fpp_plasma");await frames(85)
 game._action("camera","tpp");await frames(35);await snap("tpp_idle")
 game.selected_power="arc";game.cooldowns["arc"]=0.;p.energy=100.;game.hud._dispatch("attack",null);game._refresh_hud();await frames(9);await snap("tpp_arc");await frames(75)
 # Explicit inspection-only rotation of the actual rendered avatar; this frame
 # is not an ordinary gameplay camera or an animation acceptance result.
 get_tree().paused=true
 p.avatar.rotation.y=PI
 await capture("tpp_front_inspection")
 get_tree().paused=false
 print("LAMP_VISUAL_DONE 5")
