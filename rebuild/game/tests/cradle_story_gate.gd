extends "res://tests/foundry_campaign_prototype.gd"
const Cradle=preload("res://world/iteration_foundry_design.gd")
func profile_data()->Dictionary:
 var w=game.world;var tris:=0;var surfaces:=0;var first:=true;var bounds:=AABB()
 for part in w._foundry_cradle.find_children("*","MeshInstance3D",true,false):
  var m:Mesh=part.mesh;surfaces+=m.get_surface_count()
  for i in m.get_surface_count():
   var a:Array=m.surface_get_arrays(i);var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array();tris+=int((idx.size() if idx.size()>0 else a[Mesh.ARRAY_VERTEX].size())/3)
  var b:AABB=part.global_transform*m.get_aabb();bounds=b if first else bounds.merge(b);first=false
 return {"tris":tris,"surfaces":surfaces,"bounds":bounds}
func field_marker()->Node3D:
 for marker in game.bonus_markers:
  if marker.get_meta("field_record_id","")=="foundry_invalid_form":return marker
 return null
func start_replay()->void:
 game.hud.show_challenge();game.hud.action.emit("expeditions_menu",null);await ticks(4);game.hud.action.emit("expedition_begin",9);await ticks(7);game.hud.action.emit("cinematic_skip",null);await ticks(15)
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_FOUNDRY_SAVE");var original:=FileAccess.get_sha256(source);var saved:=Campaign.new();check(saved.load_at(source) and saved.chapter==19,"actual previously earned checkpoint")
 saved.graphics="performance";saved.save_at();saved.save_settings();var before:=saved.snapshot()
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8);await start_replay()
 check(game.state=="play" and game.campaign.mode=="expedition" and is_instance_valid(game.world._foundry_cradle),"actual archived world and narrative landmark")
 var perf:=profile_data();check(perf.tris==5484 and perf.surfaces==3 and game.world._foundry_cradle_low,"actual original mobile asset exact triangles, three colored surfaces")
 var w=game.world;var indicator:MeshInstance3D=w._foundry_cradle_signal
 check(not indicator.visible and field_marker()!=null,"unrecovered record leaves physical memory ring hidden")
 var colliders:Array=w._static.get_children().filter(func(x):return x.has_meta("foundry_cradle"));check(colliders.size()==2,"actual shape layer for plinth and chassis")
 var space:PhysicsDirectSpaceState3D=game.live.get_world_3d().direct_space_state
 for y in [.30,2.5]:
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Cradle.CRADLE_POS+Vector3(4,y,0),Cradle.CRADLE_POS+Vector3(0,y,0),1))
  check(not hit.is_empty() and hit.collider==w._static,"real native collider blocks ray through plinth/chassis at "+str(y))
 # Ordinary walking reaches the adjacent record, not inside the prop.
 var marker:=field_marker();check(await walk(marker.global_position) and game._nearest_interaction()==marker and game._field_record_visible(marker),"physical accessible record next to actual original cradle")
 game.hud.action.emit("interact",null);await ticks(5)
 check(marker.completed and game.campaign.field_records.has("foundry_invalid_form") and indicator.visible,"durable one-time discovery activates actual diegetic indicator")
 var start:Vector3=game.player.global_position
 check(not await walk(Cradle.CRADLE_POS+Vector3(0,.15,0),140) and game.player.is_on_floor() and game.player.global_position.distance_to(Cradle.CRADLE_POS)>1.4,"real normal body cannot walk through cradle")
 var node_before:Node3D=w._foundry_cradle;game.hud.action.emit("graphics","quality");await ticks(7);var high:=profile_data()
 check(high.tris==20920 and high.surfaces==7 and not w._foundry_cradle_low and w._foundry_cradle!=node_before and indicator==w._foundry_cradle_signal and indicator.visible,"actual quality asset + persistent memory signal")
 check(high.bounds.position.distance_to(perf.bounds.position)<.045 and high.bounds.size.distance_to(perf.bounds.size)<.060,"same real high/mobile dimensions within 4cm geometry difference")
 game.hud.action.emit("graphics","performance");await ticks(7)
 check(profile_data().tris==5484 and indicator.visible and colliders.all(func(n):return is_instance_valid(n)),"profile restores actual mobile without collider or indicator reset")
 # Return to title then re-enter via the normal expedition menu.
 game.hud.action.emit("menu",null);await ticks(8);await start_replay()
 check(game.state=="play" and game.world._foundry_cradle_signal.visible and field_marker()==null,"revisit reflects saved discovery, no duplicate record")
 game.hud.action.emit("menu",null);await ticks(5)
 var disk:=Campaign.new();check(disk.load_at(),"independent disk recovery")
 var expected:=before.duplicate(true);expected.field_records["foundry_invalid_form"]=true;expected.scrap+=10
 check(disk.snapshot()==expected,"only recovered record and exact reward change")
 check(FileAccess.get_sha256(source)==original,"original earned source checkpoint unchanged")
 print("CRADLE_STORY_GATE ",checks-fails.size(),"/",checks," failures=",JSON.stringify(fails)," meters=",distance," perf=",perf," high=",high)
 if is_instance_valid(game.ambience):game.ambience.stop();game.ambience.stream=null
 if is_instance_valid(game.fx):
  for item in game.fx.audio_voices:
   if is_instance_valid(item.node):item.node.stop();item.node.stream=null
 await create_timer(.25).timeout;game.queue_free();game=null;await process_frame;await process_frame;OS.delay_msec(700);await process_frame;quit(1 if fails else 0)
