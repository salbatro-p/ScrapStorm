extends Node
const Main=preload("res://main.tscn")
const Budget=preload("res://gameplay/render_budget.gd")
var game
var busy:=false
const CLIPS:=["Idle","Strike","Magnet","Pulse","Shield"]
func _ready()->void:
 game=Main.instantiate();add_child(game)
 for i in range(10):await get_tree().process_frame
 game.campaign.graphics="performance";game.campaign.restart();game._start_chapter()
 while game.state=="loading":await get_tree().process_frame
 game._action("chapter_begin")
 for i in range(30):await get_tree().physics_frame
 game.live.process_mode=Node.PROCESS_MODE_DISABLED
 game.set_process(false);game.set_physics_process(false);game.set_process_input(false);game.set_process_unhandled_input(false)
 select(0)
func select(stage:int)->void:
 if busy:return
 busy=true
 var low:=stage%2==1
 var clip:String=CLIPS[stage >> 1]
 var player=game.player
 if not player.set_gear_render_profile(low):
  push_error("native atlas profile transition failed");return
 Budget.apply_actor(player.first_person_gear,true)
 var ap:AnimationPlayer=player.gear_animation
 ap.play(clip);ap.seek(ap.get_animation(clip).length*.5,true)
 for i in range(8):await get_tree().process_frame
 await RenderingServer.frame_post_draw
 print("PROFILE_STAGE ",stage," ",JSON.stringify({"clip":clip,"atlas":low,"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_9:select(e.physical_keycode-KEY_0)
