extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Catalog=preload("res://gameplay/field_record_catalog.gd")
const Terrain=preload("res://world/afterlight_design.gd")
var game
var n:=0
var fails:Array[String]=[]
var meters:=0.0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func ticks(k:int)->void:
 for i in k:await physics_frame
func ground(index:int,p:Vector2)->float:
 return Terrain.height_at(p) if index==5 else (.15 if index==6 else 0.0)
func walk(marker:Node3D,index:int)->bool:
 var start:Vector3=game.player.global_position;var end:Vector3=marker.global_position
 var s:=Vector2i(roundi(start.x),roundi(start.z));var target:=Vector2i(roundi(end.x),roundi(end.z))
 var minp:=Vector2i(mini(s.x,target.x)-6,mini(s.y,target.y)-6)
 var maxp:=Vector2i(maxi(s.x,target.x)+7,maxi(s.y,target.y)+7)
 var grid:=AStarGrid2D.new();grid.region=Rect2i(minp,maxp-minp);grid.cell_size=Vector2.ONE;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 var space:PhysicsDirectSpaceState3D=game.world.get_world_3d().direct_space_state
 var caps:=CapsuleShape3D.new();caps.radius=.50;caps.height=1.75
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=caps;query.collision_mask=1
 for z in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   var id:=Vector2i(x,z);var expected:=ground(index,Vector2(id))
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,expected+1.8,z),Vector3(x,expected-.35,z),1))
   var passable:bool=not hit.is_empty() and absf(hit.position.y-expected)<.23 and hit.normal.y>.65
   if passable:
    query.transform=Transform3D(Basis.IDENTITY,Vector3(x,hit.position.y+.94,z));passable=space.intersect_shape(query,1).is_empty()
   if not passable:grid.set_point_solid(id,true)
 var path:=grid.get_id_path(s,target)
 if path.is_empty():return false
 var step:=1;var before:=meters
 for i in range(1800):
  var pos:Vector3=game.player.global_position
  if pos.distance_to(end)<1.75 and game._field_record_visible(marker):
   game.player.touch_move=Vector2.ZERO;await ticks(3)
   print("AFTERWORD_WALK ",JSON.stringify({"sector":index,"id":marker.get_meta("field_record_id"),"meters":meters-before,"ticks":i,"position":str(game.player.global_position)}));return true
  while step<path.size() and Vector2(pos.x-path[step].x,pos.z-path[step].y).length()<=.40:step+=1
  var point:=Vector2(end.x,end.z) if step>=path.size() else Vector2(path[step])
  var delta:=point-Vector2(pos.x,pos.z)
  var relative:Vector3=game.player.global_basis.inverse()*Vector3(delta.x,0,delta.y).limit_length(1)
  game.player.touch_move=Vector2(relative.x,relative.z);await physics_frame
  meters+=pos.distance_to(game.player.global_position)
 game.player.touch_move=Vector2.ZERO;return false
func find_marker(id:String)->Node3D:
 for node in game.bonus_markers:
  if is_instance_valid(node) and str(node.get_meta("field_record_id",""))==id:return node
 return null
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_COMPLETED_SAVE")
 var original:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.epilogue_available(),"real earned completed checkpoint")
 if not c.epilogue_available():quit(1);return
 var before:=c.snapshot();before.camera="fpp";before.graphics="performance"
 check(c.restore(before) and c.save_at() and c.save_settings(),"isolated copy for play")
 var records:Array=Catalog.afterwords()
 check(records.size()==11,"one afterword per existing world")
 check(c.synthesis_record().is_empty() and not c.epilogue_complete(),"no assembled answer before collecting")
 var marks:Dictionary={}
 for i in range(records.size()):
  var row:Dictionary=records[i]
  var anchor:=Catalog.find(row.anchor_record)
  var next_id:String=records[i+1].id if i+1<records.size() else ""
  check(int(row.clue_index)==i+1 and row.next_record==next_id and not anchor.is_empty() and not bool(anchor.get("epilogue",false)) and int(anchor.sector)==int(row.sector),"clue links to old arc and next clue "+str(row.id))
  check(not marks.has(row.mark),"distinct reconstructed mark "+str(row.id));marks[row.mark]=true
 var early:=Campaign.new();var pre:=before.duplicate(true);pre.orison_decision=""
 pre.field_records[records[0].id]=true
 check(early.restore(pre) and not early.epilogue_available() and not early.field_records.has(records[0].id) and early.synthesis_record().is_empty(),"pre-finale save cannot forge afterword flag or solution")
 for spec:Dictionary in records:
  var id:String=spec.id;var sec:int=spec.sector
  check(not Catalog.available(sec,21).any(func(row):return row.id==id) and Catalog.available(sec,21,true).any(func(row):return row.id==id),"post-story gate "+id)
  var all:=Catalog.resolved(id,"all_voices");var quiet:=Catalog.resolved(id,"quiet_interval")
  check(not all.is_empty() and not quiet.is_empty() and all.body!=quiet.body and all.body_ar!=quiet.body_ar and Catalog.resolved(id,"").is_empty(),"actual branching bilingual narrative "+id)
  check(not early.recover_expedition_record(id,sec) and not c.discover_field_record(id),"no illegal pre-finale or normal story grant "+id)
  check(c.expedition_stat(sec).total==4 and early.expedition_stat(sec).total==3,"counts respect unlock in both saves "+id)
 game=Main.instantiate();root.add_child(game);await ticks(6)
 game._action("continue");await ticks(5)
 check(game.state=="ending_done" and game.hud._ending_body.contains("11") and not game.hud._orison_synthesis_ready,"post-finale review reveals count but not solution")
 game._action("synthesis")
 check(game.state=="ending_done","solution action gated before all clues")
 var expected:=before.duplicate(true)
 for spec:Dictionary in records:
  var id:String=spec.id;var sec:int=spec.sector
  game._action("expeditions_menu");await ticks(3)
  check(game.hud._expedition_stats[sec].total==4,"new discovery counted in real destination menu "+id)
  game._action("expedition_begin",sec);await ticks(5)
  if game.state=="cinematic":game._action("cinematic_skip")
  await ticks(16)
  check(game.state=="play" and game.campaign.mode=="expedition","actual cinematic expedition entry "+id)
  for foe in get_nodes_in_group("enemy"):foe.set_physics_process(false)
  var marker:=find_marker(id)
  check(is_instance_valid(marker) and bool(marker.get_meta("epilogue",false)),"actual in-world afterword "+id)
  if not is_instance_valid(marker):break
  if not await walk(marker,sec):check(false,"physical route failed "+id);break
  check(game.player.is_on_floor() and game._nearest_interaction()==marker,"real prompt reached on foot "+id)
  var balance:int=game.campaign.scrap
  if sec==0:
   var disk_hash:=FileAccess.get_sha256(Campaign.SAVE)
   var block:=ProjectSettings.globalize_path(Campaign.SAVE+".pending")
   check(DirAccess.make_dir_absolute(block)==OK,"isolated staging failure fixture")
   game.hud.action.emit("interact",null);await ticks(3)
   check(not marker.completed and not game.campaign.field_records.has(id) and game.campaign.scrap==balance and FileAccess.get_sha256(Campaign.SAVE)==disk_hash,"failed persistence gives no new afterword or reward")
   check(DirAccess.remove_absolute(block)==OK,"restore isolated staging access")
  game.hud.action.emit("interact",null);await ticks(4)
  check(marker.completed and game.campaign.field_records.has(id) and game.campaign.scrap==balance+10 and game.campaign.progress==0,"actual one-time reward without mission credit "+id)
  var resolved:=Catalog.resolved(id,game.campaign.orison_decision)
  check(game.radio_texts.size()==4 and game.radio_texts[2]==resolved.body and game.radio_texts[3]==resolved.body_ar,"correct actual radio branch "+id)
  game.hud.action.emit("interact",null);await ticks(3)
  check(game.campaign.scrap==balance+10,"duplicate interaction rejected "+id)
  expected.field_records[id]=true;expected.scrap+=10
  game._action("menu");await ticks(5)
  var disk:=Campaign.new()
  check(disk.load_at() and disk.snapshot()==expected,"exact persisted one-time discovery "+id)
  check(game.state=="menu","return to preserved main checkpoint "+id)
  var finished:bool=expected.field_records.size()==before.field_records.size()+11
  check(disk.epilogue_complete()==finished and disk.synthesis_record().is_empty()!=finished,"solution appears only on final genuine discovery "+id)
  var archive_now:=disk.archive_entries(game.ECHOES)
  check(archive_now.any(func(r):return r.get("id","")=="afterword_synthesis")==finished,"archive cannot spoil missing clues "+id)
  game._action("continue");await ticks(4)
  check(game.hud._orison_synthesis_ready==finished,"real review unlock button "+id)
 check(expected.field_records.size()==before.field_records.size()+11,"all afterwords recovered")
 check(game.hud._ending_body.contains("Every afterword"),"actual final review acknowledges all afterwords")
 game._action("synthesis");await ticks(3)
 check(game.state=="synthesis" and game.hud.screen=="synthesis" and game.hud._synthesis.marks.size()==11,"real payoff screen exposes all eleven reconstructed marks")
 check(game.hud._synthesis.reveal.contains("twelfth") and game.hud._synthesis.reveal.contains("spare berth"),"payoff explains small earlier details")
 game._system_back();await ticks(3)
 check(game.state=="ending_done" and game.hud.screen=="orison_review","Android back returns to ending review")
 var final:=Campaign.new();check(final.load_at() and final.snapshot()==expected and final.scrap==int(before.scrap)+110,"exact eleven new rewards")
 final.language="ar";var archive:=final.archive_entries(game.ECHOES)
 for spec:Dictionary in records:
  var resolved:=Catalog.resolved(spec.id,final.orison_decision)
  check(archive.any(func(r):return r.title==resolved.ar and r.body==resolved.body_ar),"actual localized archived branch "+str(spec.id))
 check(FileAccess.get_sha256(source)==original,"original earned checkpoint unchanged")
 var synthesis:=final.synthesis_record()
 check(synthesis.title=="التوقيع الفارغ" and synthesis.marks.size()==11 and synthesis.reveal.contains("الثانية عشرة"),"Arabic payoff data")
 game._action("language","ar");game._show_orison_outcome();game._action("synthesis");await ticks(3)
 check(game.state=="synthesis" and game.hud._synthesis.title=="التوقيع الفارغ","real Arabic payoff screen")
 game._action("synthesis_back");await ticks(2)
 check(game.state=="ending_done","Arabic payoff return")
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame
 print("EPILOGUE_RECORDS_GATE ",n-fails.size(),"/",n," meters=",meters," failures=",fails)
 quit(0 if fails.is_empty() else 1)
