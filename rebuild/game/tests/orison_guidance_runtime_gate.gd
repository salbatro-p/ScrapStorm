extends SceneTree
const Main=preload("res://main.tscn")
const Receiver=preload("res://world/orison_receivers.gd")
var game:Node
var n:=0
var fails:Array[String]=[]
var distance:=0.0
var ar:bool="--qa-guidance-ar" in OS.get_cmdline_user_args()
func l(en:String,arabic:String)->String:return arabic if ar else en
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1;print("CHECK ","PASS " if ok else "FAIL ",label)
 if not ok:fails.append(label)
func tick(count:int)->void:
 for i in count:
  var prev:Vector3=game.player.global_position
  await physics_frame
  distance+=prev.distance_to(game.player.global_position)
func target_walk(limit:int,stop_distance:=.20,progress_goal:=-1,enter_court:=false)->bool:
 for i in limit:
  if (progress_goal>=0 and game.campaign.progress>=progress_goal) or (enter_court and game.counterpart._inside(game.player.global_position)):
   game.player.touch_move=Vector2.ZERO;await tick(10);return true
  var at:Node3D=game._navigation_target()
  if not is_instance_valid(at):return false
  var pos:Vector3=game.player.global_position
  var v:=Vector3(at.global_position.x-pos.x,0,at.global_position.z-pos.z)
  if v.length()<stop_distance:
   game.player.touch_move=Vector2.ZERO;await tick(10);return true
  var dir:Vector3=game.player.global_basis.inverse()*v.limit_length(1.0)
  game.player.touch_move=Vector2(dir.x,dir.z);await tick(1)
 game.player.touch_move=Vector2.ZERO;return false
func read_goal()->String:
 game._refresh_hud()
 return str(game.hud._data.objective)
func run()->void:
 game=Main.instantiate();root.add_child(game);await process_frame
 var d:Dictionary=game.campaign.snapshot();d.chapter=20;d.ending="awaken";d.afterlight_decision="transmit";d.harbor_decision="blueprints";d.meridian_decision="broadcast";d.cinder_decision="cadence";d.foundry_decision="keep_templates";d.has_checkpoint=true;d.camera="tpp" if ar else "fpp";d.language="ar" if ar else "en"
 check(game.campaign.restore(d),"isolated chapter21 fixture");game._start_chapter()
 for i in 200:
  if game.state=="chapter":break
  await process_frame
 game.hud.action.emit("chapter_begin",null);await tick(20)
 check(read_goal()==l("Enter the receiver court","ادخل ساحة المستقبل"),"first visible goal points to court, not locked cyan")
 check(await target_walk(1000,.20,-1,true),"actual entry guided by compass target")
 for room in range(3):
  if room>0:
   # After physical crossing the guide should indicate the next court's start.
   for i in 60:
    if game.counterpart._inside(game.player.global_position):break
    var node:Node3D=game._navigation_target()
    var v:Vector3=node.global_position-game.player.global_position;v.y=0
    var local_dir:Vector3=game.player.global_basis.inverse()*v.limit_length(1)
    game.player.touch_move=Vector2(local_dir.x,local_dir.z);await tick(1)
   game.player.touch_move=Vector2.ZERO;await tick(8)
  var before:=read_goal()
  check(before.contains(l("RECORD","سجّل")),"actual idle cue room "+str(room)+": "+before)
  game.hud.action.emit("counterpart",null);await tick(2)
  check(game.counterpart.state=="recording" and read_goal().contains(l("wait","انتظر")),"actual recording cue "+str(room))
  # Follow changing guide (via corner for baffle rooms) without hidden positions.
  var cyan:Vector3=Receiver.ROOMS[room].a
  for i in 400:
   var at:Node3D=game._navigation_target()
   var p:Vector3=game.player.global_position;var vec:=Vector3(at.global_position.x-p.x,0,at.global_position.z-p.z)
   if p.distance_to(cyan)<.35:game.player.touch_move=Vector2.ZERO
   else:
    var local_dir:Vector3=game.player.global_basis.inverse()*vec.limit_length(1)
    game.player.touch_move=Vector2(local_dir.x,local_dir.z)
   await tick(1)
   if game.counterpart.state=="ready":break
  game.player.touch_move=Vector2.ZERO
  print("GUIDANCE_TRACE ",room," ",game.counterpart.state," elapsed=",game.counterpart.elapsed," player=",game.player.global_position," distance=",game.counterpart.travel," goal=",read_goal())
  check(game.counterpart.state=="ready" and read_goal().contains(l("18 charge","١٨ شحنة")),"ready cue + real recording "+str(room))
  game.hud.action.emit("counterpart",null);await tick(3)
  check(game.counterpart.state=="playing" and read_goal().contains(l("ivory","العاجي")),"replay directs ivory "+str(room))
  check(await target_walk(300),"actual guided walk to ivory "+str(room))
  for i in 340:
   if game.world.orison_system.opened[room]:break
   await tick(1)
  check(game.world.orison_system.opened[room],"paired receiver physically opens "+str(room))
  if not game.world.orison_system.opened[room]:break
  check(read_goal().contains(l("lift","ارتفاع")) or read_goal().contains(l("open seal","المفتوح")),"door state cue "+str(room))
  for i in 100:
   if game.world.orison_system.door_shapes[room].disabled:break
   await tick(1)
  check(read_goal()==l("Walk through the open seal","اعبر الختم المفتوح سيراً"),"cross cue only after collision removed "+str(room))
  check(await target_walk(400,.20,room+1),"guided physical gate cross "+str(room))
  check(game.campaign.progress==room+1,"physical campaign progress "+str(room))
 check(game.campaign.progress==3,"all three seals by guidance")
 print("ORISON_GUIDANCE_RUNTIME ",n-fails.size(),"/",n," path_m=",distance," failures=",JSON.stringify(fails))
 game.queue_free();await process_frame;OS.delay_msec(500);await process_frame;quit(1 if fails else 0)
