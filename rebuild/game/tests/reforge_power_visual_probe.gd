extends SceneTree
const Main=preload("res://main.tscn")
var game
var output:=""
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for i in n:
  await process_frame
  await RenderingServer.frame_post_draw
func capture(name:String)->void:
 await frames(2)
 var image:=root.get_texture().get_image()
 if image==null or image.is_empty():printerr("NO_IMAGE ",name);return
 var result:=image.save_png(output+"/"+name+".png")
 print("VISUAL_FRAME ",name," ",image.get_size()," ",result)
func run()->void:
 output=OS.get_environment("SCRAPSTORM_VISUAL_OUTPUT")
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await frames(3)
 game.hud._dispatch("developer_menu",null);await capture("developer_stages_en")
 game.hud.set_language("ar");await capture("developer_stages_ar")
 game.hud.set_language("en")
 game.hud._dispatch("developer_page",2);await capture("developer_stages_final_page")
 game._action("developer_stage",5)
 for i in 400:
  if game.state=="chapter":break
  await process_frame
 game._action("chapter_begin");await frames(15)
 game._action("lamp");await capture("deep_lamp_off")
 game._action("lamp");await capture("deep_lamp_on")
 game._action("menu");await frames(2)
 game._action("developer_stage",8)
 for i in 400:
  if game.state=="chapter":break
  await process_frame
 game._action("chapter_begin");await frames(5)
 for i in 4:
  game._action("power_next")
  await get_tree_timer()
 await capture("plasma_hud")
 game._action("attack");await capture("plasma_fire")
 game._action("camera","tpp");await frames(12);await capture("plasma_tpp")
 game.queue_free();await frames(3);quit()
func get_tree_timer()->void:
 await create_timer(.6).timeout
