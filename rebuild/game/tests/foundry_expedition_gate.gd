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
func duct(i:int,reverse:bool)->void:
 var row:Dictionary=Design.DOCKS[i];var x:float=row.x;var z:float=row.z;var sign_:float=-1.0 if reverse else 1.0
 check(await walk(Vector3(x,.15,z+4.2*sign_)),"ordinary route to duct "+str(i)+" reverse="+str(reverse))
 game.hud.action.emit("foldframe",null);await ticks(48)
 check(game.player.foldframe.state=="compact","real expedition compact action")
 check(await walk(Vector3(x,.15,z-4.2*sign_)),"actual clearance crossing")
 game.hud.action.emit("foldframe",null);await ticks(48)
 check(game.player.foldframe.state=="normal" and game.player.is_on_floor(),"safe restored stance")
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_FOUNDRY_SAVE");var original:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.chapter==19 and c.expedition_sectors().size()==10,"actual earned 20-chapter checkpoint")
 c.camera_mode="fpp";c.save_at();c.save_settings();var before:=c.snapshot()
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 game.hud.show_challenge();game.hud.action.emit("expeditions_menu",null);await ticks(3)
 check(game.hud._expedition_stats[9]=={"recovered":0,"total":3},"actual tenth card undiscovered count")
 game.hud.action.emit("expedition_begin",9);await ticks(5)
 check(game.state=="cinematic" and game.hud._cinematic_title=="Iteration Foundry","unique cinematic tenth return")
 game.hud.action.emit("cinematic_skip",null);await ticks(14)
 check(game.state=="play" and game.campaign.mode=="expedition" and game.player.foldframe!=null,"actual sector replay includes Foldframe")
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 await collect("foundry_invalid_form")
 for i in range(3):await duct(i,false)
 check(await walk(Vector3(0,.15,-43.9)) and await walk(Vector3(31,.15,-43.9)),"route around physical service cell roofs")
 await collect("9:signal");await collect("foundry_template_archive")
 check(game.campaign.expedition_stat(9)=={"recovered":3,"total":3} and game.campaign.progress==0,"all three actual discoveries, no story credit")
 check(await walk(Vector3(31,.15,-44)) and await walk(Vector3(0,.15,-44)),"return route around service cells")
 for i in [2,1,0]:await duct(i,true)
 check(await walk(Vector3(-15,.15,27)) and game.player.global_position.z>26 and game.player.is_on_floor(),"actual return to first bank beyond stopping envelope: "+str(game.player.global_position))
 game.hud.action.emit("menu",null);await ticks(5)
 var disk:=Campaign.new();check(disk.load_at(),"independent original story checkpoint")
 var expected:=before.duplicate(true);expected.field_records["foundry_invalid_form"]=true;expected.field_records["foundry_template_archive"]=true;expected.echoes["9:signal"]=true
 expected.scrap+=int(Catalog.find("foundry_invalid_form").reward)+int(Catalog.find("foundry_template_archive").reward)+7
 check(disk.snapshot()==expected,"only actual records and one-time earned rewards, choices and checkpoint unchanged")
 check(not disk.recover_expedition_echo(9) and not disk.recover_expedition_record("foundry_invalid_form",9),"no duplicate recovery reward")
 check(FileAccess.get_sha256(source)==original,"original earned source checkpoint unchanged")
 print("FOUNDRY_EXPEDITION_GATE ",checks-fails.size(),"/",checks," walk=",distance," failures=",JSON.stringify(fails))
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 if is_instance_valid(game.fx):
  for item in game.fx.audio_voices:
   if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout
 game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
