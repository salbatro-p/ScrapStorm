extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Arrival=preload("res://gameplay/expedition_arrival.gd")
var game
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func inspect_path(points:Array[Vector3],tag:String)->void:
 var q:=PhysicsShapeQueryParameters3D.new();var s:=SphereShape3D.new();s.radius=.16;q.shape=s;q.collision_mask=1;q.exclude=[game.player.get_rid()]
 var space:PhysicsDirectSpaceState3D=game.live.get_world_3d().direct_space_state
 var blocked:=0;var obstruction:=[]
 for point in points:
  q.transform=Transform3D(Basis.IDENTITY,point)
  var hits:=space.intersect_shape(q,1)
  if not hits.is_empty():
   blocked+=1
   if obstruction.size()<3:obstruction.append({"point":str(point),"body":str(hits[0].collider.name)})
 check(blocked==0,tag+" swept camera samples="+str(points.size())+" blocked="+str(blocked)+" "+str(obstruction))
func run()->void:
 var seed:=Campaign.new();seed.restore({"version":1,"chapter":17,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","has_checkpoint":true,"upgrades":{},"graphics":"performance"});seed.save_at()
 root.size=Vector2i(1280,720);game=Main.instantiate();root.add_child(game);await ticks(8)
 var saved:=FileAccess.get_sha256(Campaign.SAVE)
 for mode in ["fpp","tpp"]:
  for sector in [8]:
   var tag:String=str(mode)+"/"+str(sector)
   game.campaign.camera_mode=mode;game.campaign.save_settings()
   game.hud.show_challenge();game.hud.action.emit("expeditions_menu",null);game.hud.action.emit("expedition_begin",sector);await ticks(5)
   check(game.state=="cinematic" and game.cinematic_camera.current and not game.player.active,tag+" cinematic owns camera; simulated gameplay stopped")
   check(game.hud.screen=="cinematic" and game.hud._cinematic_title==Campaign.SECTORS[sector],tag+" sector-specific title")
   if game.state!="cinematic" or not is_instance_valid(game.cinematic_camera):quit(1);return
   var p:Vector3=game.player.global_position;var hp:float=game.player.health;var story:Dictionary=game.campaign.snapshot()
   var points:Array[Vector3]=[]
   # Sample actual production path, not a separate hand-drawn approximation.
   var initial:Vector3=game.cinematic_camera.global_position
   for i in range(81):
    var t:=float(i)/80.0
    var pose:=Arrival.pose(sector,game.cinematic_anchor,game.player.camera.global_transform,t,false)
    points.append(pose.transform.origin)
   game.player.touch_move=Vector2.ONE;await ticks(16)
   check(game.player.global_position==p and game.player.health==hp and game.campaign.snapshot()==story,tag+" player and progress frozen during shot")
   if mode=="fpp":
    game.hud.action.emit("cinematic_skip",null);await ticks(4)
    check(game.state=="play" and game.player.active and game.player.camera.current and not is_instance_valid(game.cinematic_camera),tag+" skip safely hands back controls")
   else:
    var last:Transform3D=game.cinematic_camera.global_transform
    for i in range(340):
     if game.state=="play":break
     last=game.cinematic_camera.global_transform
     await physics_frame
    check(game.state=="play" and game.player.camera.current and not is_instance_valid(game.cinematic_camera),tag+" natural completion hands back camera")
    var max_jump:=last.origin.distance_to(game.player.camera.global_position)
    for i in range(4):
     var prev:Vector3=game.player.camera.global_position
     await physics_frame
     max_jump=maxf(max_jump,prev.distance_to(game.player.camera.global_position))
    check(max_jump<=.35,tag+" no camera snap at actual frame boundary m="+str(max_jump))
   await ticks(4);inspect_path(points,tag)
   check(FileAccess.get_sha256(Campaign.SAVE)==saved,tag+" checkpoint byte-identical")
   game.hud.action.emit("menu",null);await ticks(4)
 game.campaign.reduced_motion=true;game.campaign.save_settings();game.hud.show_challenge();game.hud.action.emit("expeditions_menu",null);game.hud.action.emit("expedition_begin",8);await ticks(5)
 check(game.cinematic_duration==Arrival.REDUCED_DURATION,"reduced motion shorter duration")
 var still:Transform3D=game.cinematic_camera.global_transform
 await ticks(24)
 check(game.cinematic_camera.global_transform.is_equal_approx(still),"reduced motion static camera")
 game._action("cinematic_skip");await ticks(3)
 check(game.state=="play" and game.player.camera.current,"reduced motion skip works")
 check(FileAccess.get_sha256(Campaign.SAVE)==saved,"all cinematic runs preserve save")
 game.queue_free();await process_frame;OS.delay_msec(500);await process_frame
 print("CINDER_ARRIVAL_GATE ",checks-failures,"/",checks)
 quit(1 if failures else 0)
