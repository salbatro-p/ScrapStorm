extends SceneTree
## Physically walks every authored optional record using the normal Player
## movement vector in real production scenes. Seeded chapter fixtures with
## hostile simulation paused isolate navigation/interaction, not campaign.
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Catalog=preload("res://gameplay/field_record_catalog.gd")
const Design=preload("res://world/afterlight_design.gd")
var game
var grid:AStarGrid2D
var checks:=0
var fails:=0
var meters:=0.0
var recovered:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func build_grid(index:int)->void:
 grid=AStarGrid2D.new();grid.region=Rect2i(-59,-53,119,107) if index==7 else (Rect2i(-53,-48,107,97) if index==5 else (Rect2i(-55,-52,111,105) if index==6 else Rect2i(-38,-38,77,77)));grid.cell_size=Vector2.ONE;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 var space:PhysicsDirectSpaceState3D=game.live.get_world_3d().direct_space_state
 var capsule:=CapsuleShape3D.new();capsule.radius=.50;capsule.height=1.75
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=capsule;query.collision_mask=1
 for z in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   var id:=Vector2i(x,z)
   var expected:=Design.height_at(Vector2(id)) if index==5 else (.15 if index==6 else 0.0)
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,expected+1.8,z),Vector3(x,expected-.35,z),1))
   var passable:bool=not hit.is_empty() and absf(hit.position.y-expected)<.24 and hit.normal.y>.65
   if passable:
    query.transform=Transform3D(Basis.IDENTITY,Vector3(x,hit.position.y+.94,z));passable=space.intersect_shape(query,1).is_empty()
   if not passable:grid.set_point_solid(id,true)
func nearest(p:Vector3)->Vector2i:
 var center:=Vector2i(roundi(p.x),roundi(p.z))
 for r in range(6):
  for x in range(-r,r+1):
   for y in range(-r,r+1):
    var v:=center+Vector2i(x,y)
    if grid.region.has_point(v) and not grid.is_point_solid(v):return v
 return center
func walk(marker:Node3D)->bool:
 var route:=grid.get_id_path(nearest(game.player.global_position),nearest(marker.global_position))
 if route.is_empty():return false
 var step:=1;var start:=meters
 for i in range(6500):
  var pos:Vector3=game.player.global_position
  var end:Vector3=marker.global_position
  if pos.distance_to(end)<1.8 and game._field_record_visible(marker):
   game.player.touch_move=Vector2.ZERO;await ticks(3)
   print("FIELD_WALK ",JSON.stringify({"id":marker.get_meta("field_record_id",marker.get_meta("echo_id","")),"meters":meters-start,"ticks":i,"remaining":game.player.global_position.distance_to(end)}));return true
  while step<route.size():
   if Vector2(pos.x-route[step].x,pos.z-route[step].y).length()>.42:break
   step+=1
  var target:=Vector2(end.x,end.z) if step>=route.size() else Vector2(route[step])
  var d:=target-Vector2(pos.x,pos.z)
  var body:Vector3=game.player.global_basis.inverse()*Vector3(d.x,0,d.y).limit_length(1)
  game.player.touch_move=Vector2(body.x,body.z);await physics_frame
  meters+=game.player.global_position.distance_to(pos)
 game.player.touch_move=Vector2.ZERO;return false
func wall_between(marker:Node3D)->StaticBody3D:
 var a:Vector3=game.player.global_position;var b:Vector3=marker.global_position
 var wall:=StaticBody3D.new();wall.collision_layer=1;wall.collision_mask=2
 var c:=CollisionShape3D.new();var mesh:=BoxShape3D.new();mesh.size=Vector3(3,2.4,.2);c.shape=mesh;c.position.y=1.2;wall.add_child(c);root.add_child(wall)
 wall.global_position=(a+b)*.5
 var aim:=Vector3(b.x,wall.global_position.y,b.z)
 if aim.distance_to(wall.global_position)>.05:wall.look_at(aim,Vector3.UP)
 return wall
func run()->void:
 var c:=Campaign.new()
 var ids:Dictionary={}
 for spec:Dictionary in Catalog.RECORDS:
  check(not ids.has(spec.id) and spec.reward>0 and spec.reward<=10 and spec.body!=spec.body_ar,"stable bilingual record "+spec.id);ids[spec.id]=true
  check(not Catalog.available(spec.sector,spec.chapter-1).any(func(a):return a.id==spec.id),"future record cannot spawn "+spec.id)
 check(not c.discover_field_record("fake") and c.scrap==0,"unknown id rejected")
 check(not c.discover_field_record("harbor_vault") and c.field_records.is_empty(),"future/foreign record rejected")
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 var last_chapters:=[1,3,6,7,9,11,13,15]
 for sector in range(8):
  var idx:int=last_chapters[sector]
  check(game.campaign.restore({"version":1,"chapter":idx,"ending":"awaken" if idx>=10 else "","afterlight_decision":"transmit" if idx>=12 else "","harbor_decision":"blueprints" if idx>=14 else "","upgrades":{},"has_checkpoint":true,"graphics":"performance"}),"isolated valid chapter fixture "+str(idx+1))
  game._start_chapter();await ticks(5);game._action("chapter_begin");await ticks(5)
  # Freeze only hostiles for isolated collectible navigation; no movement/collider bypass.
  for e in get_nodes_in_group("enemy"):
   if game.live.is_ancestor_of(e):e.set_physics_process(false)
  var targets:Array=game.bonus_markers.filter(func(n):return n.has_meta("field_record_id"))
  check(targets.size()==2,"two actual local artifact nodes sector "+str(sector))
  build_grid(sector)
  var before_archive:Array=game.campaign.archive_entries(game.ECHOES)
  for target in targets:
   var id:String=target.get_meta("field_record_id")
   var spec:=Catalog.find(id)
   check(not before_archive.any(func(r):return r.title==spec.title),"no unrecovered record exposed in archive "+id)
   check(target.label.visibility_range_end==8.5 and target.get_child_count()==4,"local in-world artifact no distant beacon "+id)
   if not await walk(target):
    check(false,"actual route failed "+id);continue
   check(game.player.is_on_floor() and game._nearest_interaction()==target,"physical reachable normal prompt "+id)
   if sector==0 and recovered==0:
    var wall:=wall_between(target);await ticks(3)
    var prior: int=game.campaign.scrap
    check(not game._field_record_visible(target) and game._nearest_interaction()!=target,"real intervening wall blocks artifact")
    game._interact();check(not game.campaign.field_records.has(id) and game.campaign.scrap==prior,"cannot collect through wall")
    wall.queue_free();await ticks(4)
   var before:int=game.campaign.scrap;var progress:int=game.campaign.progress
   game.hud.action.emit("interact",null)
   check(game.campaign.field_records.has(id) and target.completed and game.campaign.scrap==before+int(spec.reward),"actual collection and exact reward "+id)
   check(game.campaign.progress==progress and not target.label.visible,"optional record cannot substitute mandatory mission "+id)
   var after:int=game.campaign.scrap
   game.hud.action.emit("interact",null)
   check(game.campaign.scrap==after and not game.campaign.discover_field_record(id),"duplicate reward rejected "+id)
   recovered+=1
  check(game.campaign.field_records.size()==2,"both actual records collected "+str(sector))
  var path:="user://records-sector%d.json"%sector
  check(game.campaign.save_at(path),"checkpoint writes optional records")
  var restored:=Campaign.new();check(restored.load_at(path) and restored.field_records==game.campaign.field_records and restored.scrap==game.campaign.scrap,"independent checkpoint readback")
  restored.language="ar";var rows:=restored.archive_entries(game.ECHOES)
  for target in targets:
   var spec:=Catalog.find(str(target.get_meta("field_record_id")))
   check(rows.any(func(r):return r.title==spec.ar and r.body==spec.body_ar),"actual localized archive row "+str(spec.id))
  game.campaign.restore(restored.snapshot());game._start_chapter();await ticks(5)
  check(game.bonus_markers.filter(func(n):return n.has_meta("field_record_id")).is_empty(),"collected artifact does not respawn after checkpoint")
 check(recovered==16,"all sixteen actual field records reached")
 game.queue_free();await process_frame;OS.delay_msec(700);await process_frame
 print("FIELD_RECORD_GATE ",checks-fails,"/",checks," records=",recovered," meters=",meters)
 quit(1 if fails else 0)
