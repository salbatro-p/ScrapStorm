extends SceneTree
## Fixture-only validation of live language changes (not an independent campaign).
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:=0

func _initialize()->void:
 call_deferred("run")

func check(ok:bool,label:String)->void:
 checks+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1

func tick(n:int)->void:
 for i in range(n):await physics_frame

func switch(code:String)->void:
 game._action("settings")
 check(game.state=="settings","settings opened")
 game._action("language",code)
 game._action("settings_back")
 check(game.state=="pause","return to same pause")
 game._action("resume")
 check(game.state=="play","resume same sector")

func chapter(index:int)->void:
 game.campaign.chapter=index
 game.campaign.progress=0
 game._start_chapter()
 await tick(5)
 game._action("chapter_begin")
 await tick(5)

func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate()
 root.add_child(game)
 await tick(8)
 game.campaign.restart()
 game.campaign.language="en"
 await chapter(0)
 var support:Node3D
 for obj in get_nodes_in_group("destructible"):
  if bool(obj.get_meta("mission_target",false)):support=obj;break
 if not is_instance_valid(support):
  push_error("Missing actual support")
  quit(2);return
 var marker:Node3D=game.demolition_markers[support.get_instance_id()]
 var world_id:int=game.live.get_instance_id()
 var marker_id:=marker.get_instance_id()
 var marker_pos:=marker.global_position
 var hp_before:float=float(support.get_meta("hp"))
 game._damage_target(support,15,support.global_position)
 var hp_pending:float=float(support.get_meta("hp"))
 var suffix:="  "+str(ceili(hp_pending))+"/"+str(int(support.get_meta("max_hp",72)))
 game.player.take_damage(1.0,game.player.global_position+Vector3.FORWARD)
 check(marker.label.text=="LOCK"+suffix and hp_before-hp_pending==15,"actual support damage label")
 check(game.radio_speaker=="BLACK BOX" and game.radio_line==game.RADIO[0][1],"active English opening")
 check(game.hp_notice=="Integrity damaged","actual incoming damage notice")
 var progress:int=game.campaign.progress
 var player_pos:Vector3=game.player.global_position
 game._action("pause")
 var radio_remaining:float=game.radio_time
 var notice_remaining:float=game.notice_time
 switch("ar")
 check(game.live.get_instance_id()==world_id and marker.get_instance_id()==marker_id,"same live world and marker instance")
 check(marker.global_position==marker_pos and game.player.global_position==player_pos,"no teleport or rebuild")
 check(marker.label.text=="قفل"+suffix and marker.label.text_direction==TextServer.DIRECTION_RTL,"live Arabic damage label and shaping")
 check(game.radio_speaker=="الصندوق الأسود" and game.radio_line==game.RADIO[0][3],"same active radio in Arabic")
 check(game.hp_notice=="تضرر الهيكل","same active damage notice in Arabic")
 check(game.radio_time==radio_remaining and game.notice_time==notice_remaining,"remaining subtitle and notice duration preserved")
 check(game.campaign.progress==progress and float(support.get_meta("hp"))==hp_pending,"damage and progress unchanged")
 check(game.bonus_markers[0].label.text=="صدى الأرشيف","live archive echo localized")
 game._action("pause")
 switch("en")
 check(marker.label.text=="LOCK"+suffix and game.hp_notice=="Integrity damaged","English restored with damage values")
 check(game.radio_line==game.RADIO[0][1],"English radio restored")
 game._damage_target(support,999,support.global_position)
 check(marker.completed and not marker.label.visible,"completed marker hidden")
 game._on_mission_complete()
 check(game.exit_marker.label.text=="EXTRACTION","extraction fixture in English")
 game._action("pause")
 switch("ar")
 check(game.exit_marker.label.text=="بوابة العبور","live extraction localized")
 check(marker.completed and not marker.label.visible,"language never revives completed marker")
 check(game.hp_notice=="اكتمل الهدف. بلغ بوابة العبور.","translated objective-complete notice")
 # Ordered relay fixture, using real marker creation and committed relay state.
 await chapter(1)
 check(game.mission_markers.size()==3,"real ordered relay fixture")
 var second:Node3D=game.mission_markers[1]
 check(second.label.text=="مرحّل 02" and bool(second.get_meta("relay_locked",false)),"Arabic locked relay")
 var relay_id:=second.get_instance_id()
 game._action("pause")
 switch("en")
 check(second.get_instance_id()==relay_id and second.label.text=="RELAY 02" and bool(second.get_meta("relay_locked",false)),"ordered relay localizes without unlocking")
 # Frozen relay: fixture puts player near real conduit, then calls production ability.
 await chapter(4)
 var frozen:Node3D=game.mission_markers[0]
 check(frozen.label.text=="FROZEN · PULSE" and bool(frozen.get_meta("relay_locked",false)),"real frozen relay")
 game.player.global_position=frozen.global_position+Vector3(1.2,.15,.6)
 await tick(5)
 game._action("pulse")
 check(not bool(frozen.get_meta("relay_locked",true)) and frozen.label.text=="CONDUIT · OPEN","actual pulse opens conduit")
 game._action("pause")
 switch("ar")
 check(frozen.label.text=="القناة · مفتوحة" and not bool(frozen.get_meta("relay_locked",true)),"opened state localizes without refreezing")
 check(game.hp_notice=="تكسر الجليد · فعّل القناة","live pulse notice localized")
 # Boss marker fixture, then switch again without modifying combat entity.
 await chapter(2)
 var boss:Node3D=game.active_boss
 var hp:float=boss.health
 var boss_marker:Node3D=game.mission_markers[0]
 check(boss_marker.label.text=="حارس القفل","Arabic boss marker")
 game._action("pause");switch("en")
 check(boss_marker.label.text=="LOCK GUARDIAN" and boss.health==hp,"boss marker localizes and health stays")
 game.queue_free()
 await process_frame
 OS.delay_msec(750)
 await process_frame
 print("LIVE_LOCALIZATION_GATE ",checks-failures,"/",checks)
 quit(1 if failures else 0)
