extends "res://tests/foundry_campaign_prototype.gd"
## Real earned checkpoint, cinematic return and ordinary touch input. Enemy
## simulation paused only to isolate the irreversible discovery transaction.
const Catalog=preload("res://gameplay/field_record_catalog.gd")
func find_marker(id:String)->Node3D:
 for marker in game.bonus_markers:
  if str(marker.get_meta("field_record_id",marker.get_meta("echo_id","")))==id:return marker
 return null
func collect(id:String)->void:
 var marker:=find_marker(id)
 check(is_instance_valid(marker),"actual marker "+id)
 if not is_instance_valid(marker):return
 var found:bool=await walk(marker.global_position)
 check(found and game._nearest_interaction()==marker and game._field_record_visible(marker),"ordinary input to visible marker "+id)
 if not found:return
 game.hud.action.emit("interact",null);await ticks(6)
 check(marker.completed,"actual discovery "+id)
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_ORISON_SAVE");var original:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.chapter==21 and c.expedition_sectors().size()==11,"actual earned 22-chapter checkpoint")
 c.camera_mode="fpp";c.save_at();c.save_settings();var before:=c.snapshot()
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 game.hud.show_challenge();game.hud.action.emit("expeditions_menu",null);await ticks(3)
 var expected_total:int=4 if c.epilogue_available() else 3
 check(game.hud._expedition_stats[10]=={"recovered":0,"total":expected_total},"actual eleventh card undiscovered count")
 game.hud.action.emit("expedition_begin",10);await ticks(5)
 check(game.state=="cinematic" and game.hud._cinematic_title=="Orison Array","unique cinematic eleventh return")
 game.hud.action.emit("cinematic_skip",null);await ticks(14)
 check(game.state=="play" and game.campaign.mode=="expedition" and game.world.orison_system.door_shapes.all(func(s):return s.disabled),"completed gates open in real expedition without reward")
 check(await walk(Vector3(0,.015,14.0)),"walk from vestibule to chamber")
 await collect("10:signal");await collect("orison_second_signature")
 for p in [Vector3(0,.015,4.0),Vector3(4.5,.015,3.8),Vector3(4.5,.015,-4.3),Vector3(0,.015,-7.0),Vector3(4.5,.015,-7.0),Vector3(4.5,.015,-15.0),Vector3(-4.5,.015,-15.0)]:
  check(await walk(p),"normal physical route between open seals "+str(p))
 await collect("orison_unsent_reply")
 check(game.campaign.expedition_stat(10)=={"recovered":3,"total":expected_total} and game.campaign.progress==0,"three legacy discoveries, no story mission credit")
 if c.epilogue_available():check(is_instance_valid(find_marker("afterword_orison_reply")) and not game.campaign.field_records.has("afterword_orison_reply"),"new afterword stays a separate discovery")
 game.hud.action.emit("menu",null);await ticks(5)
 var disk:=Campaign.new();check(disk.load_at(),"independent original story checkpoint")
 var expected:=before.duplicate(true);expected.field_records["orison_second_signature"]=true;expected.field_records["orison_unsent_reply"]=true;expected.echoes["10:signal"]=true
 expected.scrap+=int(Catalog.find("orison_second_signature").reward)+int(Catalog.find("orison_unsent_reply").reward)+7
 check(disk.snapshot()==expected,"only recovered records and exact one-time rewards")
 check(not disk.recover_expedition_echo(10) and not disk.recover_expedition_record("orison_second_signature",10),"no duplicate reward")
 check(FileAccess.get_sha256(source)==original,"earned original checkpoint unchanged")
 print("ORISON_EXPEDITION_GATE ",checks-fails.size(),"/",checks," walk=",distance," failures=",JSON.stringify(fails))
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 if is_instance_valid(game.fx):
  for item in game.fx.audio_voices:
   if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout;game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
