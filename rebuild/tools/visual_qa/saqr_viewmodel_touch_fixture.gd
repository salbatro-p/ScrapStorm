extends Node
const Main=preload("res://main.tscn")
var game
var path:String
func _ready()->void:
 var args:=OS.get_cmdline_user_args();path=args[0]
 game=Main.instantiate();add_child(game)
 for i in range(5):await get_tree().process_frame
 game.campaign.graphics="performance";game.campaign.restart();game._start_chapter()
 while game.state=="loading":await get_tree().process_frame
 game._action("chapter_begin")
 for i in range(35):await get_tree().physics_frame
 await capture("fpp-idle")
 game.player.animate_attack("arc")
 for i in range(13):await get_tree().physics_frame
 await capture("fpp-right-strike")
 for i in range(30):await get_tree().physics_frame
 game.player.animate_attack("magnet")
 for i in range(13):await get_tree().physics_frame
 await capture("fpp-left-magnet")
 for i in range(35):await get_tree().physics_frame
 # QA-only exercise of real HUD layout, not a claim of campaign progression.
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.hud.update_hud({"unlocks":{"slow":true,"meteor":true,"thread":true,"forge":true,"prism":true,"counterpart":true,"inertia":true,"foldframe":true},"lamp_available":true})
 await get_tree().process_frame
 await capture("full-right-layout")
 record_rects("right")
 game.hud.set_runtime_preferences({"touch_layout":"left_aim"})
 await get_tree().process_frame
 await capture("full-left-layout")
 record_rects("left")
 # Capture exact projected silhouette separately for overlap measurement.
 game.hud.hide();var player=game.player
 player.camera.cull_mask=2
 await capture("mask-arms")
 player.first_person_gear.hide();player.support_gear.hide();player.viewmodel_fill.hide()
 await capture("mask-background")
 get_tree().quit()
func capture(label:String)->void:
 await RenderingServer.frame_post_draw
 var result:=get_viewport().get_texture().get_image().save_png(path+"-"+label+".png")
 print("RENDER_CAPTURE ",label," result=",result)

func record_rects(layout:String)->void:
 var rects:Array=[]
 for b:Button in game.hud._buttons:
  if b.is_visible_in_tree() and not b.disabled:
   var r:=b.get_global_rect();rects.append([r.position.x,r.position.y,r.size.x,r.size.y])
 var move:Control=game.hud._hud.get("move_guide")
 if is_instance_valid(move):
  var r:=move.get_global_rect();rects.append([r.position.x,r.position.y,r.size.x,r.size.y])
 print("LAYOUT_RECTS ",JSON.stringify({"layout":layout,"viewport":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"rects":rects}))
