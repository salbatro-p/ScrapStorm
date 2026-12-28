extends "res://tests/cinder_expedition_gate.gd"
## Navigation and persistence isolation. The input is the genuinely earned
## afterword-complete checkpoint from the previous exact candidate. Enemy
## physics is paused; no teleport, inventory grant, or direct HP writes.
func build_harbor_grid()->void:
 grid=AStarGrid2D.new();grid.region=Rect2i(-55,-52,111,105);grid.cell_size=Vector2.ONE;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 var space:PhysicsDirectSpaceState3D=game.live.get_world_3d().direct_space_state
 var capsule:=CapsuleShape3D.new();capsule.radius=.50;capsule.height=1.75
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.collision_mask=1
 for z in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   var id:=Vector2i(x,z);var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,1.95,z),Vector3(x,-.2,z),1))
   var good:bool=not hit.is_empty() and absf(hit.position.y-.15)<.24 and hit.normal.y>.65
   if good:
    q.transform=Transform3D(Basis.IDENTITY,Vector3(x,hit.position.y+.94,z));good=space.intersect_shape(q,1).is_empty()
   if not good:grid.set_point_solid(id,true)
func marker(id:String)->Node3D:
 for node in game.bonus_markers:
  if is_instance_valid(node) and node.get_meta("field_record_id","")==id:return node
 return null
func actual_record(id:String,sector:int)->void:
 var target:=marker(id);check(is_instance_valid(target),"physical marker "+id)
 if not is_instance_valid(target):return
 if sector==6:build_harbor_grid()
 else:build_grid(8)
 var found:bool=await walk(target)
 check(found and game._nearest_interaction()==target,"ordinary native route "+id)
 if not found:return
 var prev:int=game.campaign.scrap;var progress:int=game.campaign.progress
 game.hud.action.emit("interact",null);await ticks(4)
 check(target.completed and game.campaign.field_records.has(id) and game.campaign.scrap==prev+int(Catalog.find(id).reward),"actual reward "+id)
 check(game.campaign.progress==progress,"no mission credit "+id)
 game.hud.action.emit("interact",null);await ticks(3)
 check(game.campaign.scrap==prev+int(Catalog.find(id).reward),"no repeat "+id)
 recovered+=1
func enter_world(sector:int)->void:
 game._action("expeditions_menu");await ticks(3)
 game._action("expedition_begin",sector);await ticks(6)
 if game.state=="cinematic":game._action("cinematic_skip")
 await ticks(16)
 check(game.state=="play" and game.campaign.mode=="expedition","actual entered sector "+str(sector))
 for foe in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(foe):foe.set_physics_process(false)
func run()->void:
 var source:=OS.get_environment("SCRAPSTORM_AFTERWORDS_SAVE");var original:=FileAccess.get_sha256(source)
 var c:=Campaign.new();check(c.load_at(source) and c.epilogue_complete(),"genuinely earned completed afterwords checkpoint")
 var before:=c.snapshot()
 for id in ["harbor_manifest","harbor_vault","cinder_shift","cinder_reserve"]:check(not c.field_records.has(id),"initially unrecovered "+id)
 check(c.synthesis_record().traces.size()==11,"before physical collection only eleven")
 c.camera_mode="tpp" if OS.get_environment("SCRAPSTORM_SUPPORTING_TPP")=="1" else "fpp";c.save_at();c.save_settings();before=c.snapshot()
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8);game._action("continue");await ticks(5)
 await enter_world(6)
 await actual_record("harbor_manifest",6);await actual_record("harbor_vault",6)
 game._action("menu");await ticks(5)
 var disk:=Campaign.new();check(disk.load_at() and disk.synthesis_record().traces.size()==12,"earned Harbor supplementary appears only after real collection")
 game._action("continue");await ticks(5)
 await enter_world(8);await actual_record("cinder_shift",8)
 check(await crossing("intake",false),"actual first Anchor crossing")
 check(await crossing("return",false),"actual second Anchor crossing")
 await actual_record("cinder_reserve",8)
 check(await crossing("return",true),"actual reverse second crossing")
 check(await crossing("intake",true),"actual reverse first crossing")
 game._action("menu");await ticks(5)
 check(disk.load_at(),"final readback")
 var expected:=before.duplicate(true)
 for id in ["harbor_manifest","harbor_vault","cinder_shift","cinder_reserve"]:
  expected.field_records[id]=true;expected.scrap+=int(Catalog.find(id).reward)
 check(disk.snapshot()==expected,"four exact rewards, all previously earned choices and progress unchanged")
 var data:=disk.synthesis_record()
 check(data.marks.size()==11 and data.traces.size()==13,"earned 13 total pages and eleven original marks")
 for title in ["The spare berth","A place in the schedule"]:
  check(data.traces.any(func(t):return t.supporting and t.old_title==title and t.anchor_recovered),"actual recovered secondary shown "+title)
 game._action("continue");await ticks(4);game._action("synthesis");await ticks(3);game._action("synthesis_trace");await ticks(3)
 check(game.state=="synthesis_trace" and game.hud._synthesis.traces.size()==13,"actual final trace UI reflects collected records")
 check(FileAccess.get_sha256(source)==original,"original earned checkpoint untouched")
 game.queue_free();await process_frame;OS.delay_msec(600);await process_frame
 print("PHYSICAL_SUPPORTING_GATE ",checks-fails,"/",checks," records=",recovered," walk_m=",meters);quit(0 if fails==0 else 1)
