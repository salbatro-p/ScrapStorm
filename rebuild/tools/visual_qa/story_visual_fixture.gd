extends Node
const Main=preload("res://main.tscn")
var game
var cam:Camera3D
var busy:=false
func _ready()->void:
 game=Main.instantiate();add_child(game)
 for i in range(8):await get_tree().process_frame
 game.campaign.graphics="quality";game.campaign.restart();game._start_chapter()
 while game.state=="loading":await get_tree().process_frame
 select(0)
func ticks(n:int)->void:
 for i in n:await get_tree().physics_frame
func set_shot_camera()->void:
 if not is_instance_valid(cam):
  cam=Camera3D.new();cam.fov=70;add_child(cam)
 cam.position=Vector3(6.0,2.2,25.4)
 cam.look_at(Vector3(3.0,3.25,19.0));cam.current=true
func frozen_enemies()->void:
 for enemy in get_tree().get_nodes_in_group("enemy"):
  enemy.process_mode=Node.PROCESS_MODE_DISABLED
func select(stage:int)->void:
 if busy:return
 busy=true
 if stage==0:
  game.campaign.language="en";game.hud.set_language("en");game._show_briefing()
 elif stage==1:
  game.campaign.language="ar";game.hud.set_language("ar");game._show_briefing()
 elif stage==2:
  game.campaign.language="en";game.hud.set_language("en");game._show_briefing();game._action("chapter_begin")
  await ticks(8);frozen_enemies();set_shot_camera()
 elif stage==3:
  for lock in get_tree().get_nodes_in_group("destructible"):
   if bool(lock.get_meta("story_support",false)):game._damage_target(lock,999.0,lock.global_position)
  await ticks(40)
 elif stage==4:
  await ticks(105)
 elif stage==5:
  game.player.global_position=game.exit_marker.global_position+Vector3.UP*.12
  await ticks(3);game._action("interact")
  while game.state=="loading":await get_tree().process_frame
  game._action("chapter_begin");await ticks(6);frozen_enemies();set_shot_camera()
 var shift:=0.0
 for shutter in game.world._roof_shutters:shift=maxf(shift,absf(shutter.position.x-float(shutter.get_meta("closed_x"))))
 var locks:=0
 for n in get_tree().get_nodes_in_group("destructible"):
  if bool(n.get_meta("story_support",false)):locks+=1
 var scars:int=game.world._generated.find_children("SeveredRoofLock_*","Node3D",true,false).size()
 await RenderingServer.frame_post_draw
 print("PROFILE_STAGE ",stage," ",JSON.stringify({"chapter":game.campaign.chapter+1,"language":game.campaign.language,"state":game.state,"lock_scars":scars,"live_locks":locks,"shutter_shift":shift,"actual_frame":Engine.get_frames_drawn()}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_5:
  select(e.physical_keycode-KEY_0)
