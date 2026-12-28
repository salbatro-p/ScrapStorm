extends Node
## Visual-only fixture using production Main/HUD, actual original assets.
## Dedicated Web build, never part of distribution or persistent user save.
const Game=preload("res://main.tscn")
var game:Node
var busy:=false
func _ready()->void:
 game=Game.instantiate();add_child(game);await get_tree().process_frame;game.touch_enabled=true;game.hud.set_touch_controls(true);print("ORISON_REVIEW_BOOT")
func setup(chapter:int,lang:String,profile:String="balanced")->void:
 if busy:return
 busy=true
 game.hud.show()
 var data:Dictionary=game.campaign.snapshot()
 data.chapter=chapter;data.ending="awaken";data.afterlight_decision="transmit";data.harbor_decision="blueprints";data.meridian_decision="broadcast";data.cinder_decision="cadence";data.foundry_decision="keep_templates";data.orison_decision="";data.language=lang;data.graphics=profile;data.camera="fpp";data.has_checkpoint=true
 game.campaign.restore(data);game.hud.set_language(lang);game._start_chapter(chapter==20)
 for i in 500:
  if game.state in ["chapter","cinematic"]:break
  await get_tree().process_frame
 if game.state=="cinematic":print("ORISON_REVIEW_CINEMATIC ",lang);await get_tree().create_timer(.6).timeout;game.hud.action.emit("cinematic_skip",null)
 for i in 200:
  if game.state=="chapter":break
  await get_tree().process_frame
 game.hud.action.emit("chapter_begin",null)
 for i in 10:await RenderingServer.frame_post_draw
 print("ORISON_REVIEW_PLAY ",chapter," ",lang," ",game.state)
 busy=false
func _input(e:InputEvent)->void:
 if not e is InputEventKey or not e.pressed or e.echo or busy:return
 match e.physical_keycode:
  KEY_F1:setup(20,"en")
  KEY_F2:setup(20,"ar","performance")
  KEY_F3:setup(21,"en")
  KEY_F4:
   if is_instance_valid(game.player):game.hud.action.emit("camera","tpp");print("ORISON_REVIEW_TPP")
  KEY_F5:
   if is_instance_valid(game.active_boss):
    # Independent camera for actual imported boss near its real arena spawn;
    # does not alter player or boss transforms. Pauses simulation for art review.
    game._set_state("pause");game.hud.hide();var c:=Camera3D.new();game.live.add_child(c);c.global_position=game.active_boss.global_position+Vector3(1.7,2.7,-5.5);c.look_at(game.active_boss.global_position+Vector3.UP*1.7);c.current=true;print("ORISON_REVIEW_BOSS")
  KEY_F7:
   if is_instance_valid(game.world) and is_instance_valid(game.world.orison_system.listening_array):
    game._set_state("pause");game.hud.hide();var c:=Camera3D.new();game.live.add_child(c);c.global_position=Vector3(-2.5,2.8,34.2);c.look_at(Vector3(-7.2,2.7,27));c.current=true;print("ORISON_REVIEW_ARRAY")
  KEY_F8:
   game._set_state("ending_done");game.hud.show();game.hud.show_expeditions(game.campaign.expedition_sectors(),game.campaign.expedition_stats());print("ORISON_REVIEW_EXPEDITIONS")
  KEY_F6:
   game._set_state("ending_done");game.hud.show();game.hud.show_orison_choice("The reply can be heard by the crew now or held in a protected interval.");print("ORISON_REVIEW_CHOICE")
