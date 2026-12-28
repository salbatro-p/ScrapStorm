extends Node3D
## Authored visual fixture: actual Main final chamber and cinematic camera,
## with a disposable post-fight pose and frozen exact phase. This is not a
## gameplay-completion test; native full routes are separate.
const Main=preload("res://main.tscn")
var game:Node
var stage:=0
var busy:=false
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 var d={"version":1,"chapter":21,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","cinder_decision":"cadence","foundry_decision":"keep_templates","has_checkpoint":true,"upgrades":{},"graphics":"performance","language":"en","camera":"fpp"}
 game.campaign.restore(d);game.touch_enabled=true;game.hud.set_touch_controls(true)
 game._start_chapter()
 for i in 600:
  if game.state=="chapter":break
  await get_tree().process_frame
 if game.state!="chapter":print("REPLY_FIXTURE_ERROR no chamber");return
 game.player.global_position=Vector3(.6,.015,-16.7);game.player.rotation.y=0
 if is_instance_valid(game.active_boss):game.active_boss.hide();game.active_boss.set_physics_process(false)
 game.campaign.orison_decision="all_voices" # visual fixture only
 game._start_cinematic("orison_reply")
 game.set_process(false)
 print("REPLY_VISUAL_BOOT")
func _input(e:InputEvent)->void:
 if busy or not e is InputEventKey or not e.pressed or e.echo:return
 if e.physical_keycode==KEY_F1:busy=true;sample()
func sample()->void:
 if stage>=24:busy=false;return
 var high:=stage>=12
 var local_id:=stage%12
 var choice: String=["all_voices","quiet_interval"][int(local_id/6)]
 var lang:String=["en","ar"][int(local_id/3)%2]
 var phase:float=[.18,.50,.91][local_id%3]
 var profile:="quality" if high else "performance"
 if game.campaign.graphics!=profile:
  game.campaign.graphics=profile;game._apply_runtime_preferences()
 game.campaign.language=lang;game.hud.set_language(lang)
 game.campaign.orison_decision=choice
 game.player.first_person_gear.hide();game.player.avatar.show()
 game.cinematic_elapsed=game.cinematic_duration*phase
 game._tick_cinematic(0.0)
 for i in 4:await RenderingServer.frame_post_draw
 print("REPLY_VISUAL_FRAME ",JSON.stringify({"id":stage,"choice":choice,"lang":lang,"phase":phase,"profile":profile,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"caption":game.hud._cinematic_caption,"title":game.hud._cinematic_title}))
 stage+=1;busy=false
