extends SceneTree
## Isolated input-path witness: actual Main + UI + physics, no save mutation
## beyond disposable fixture, no player position/velocity/debug grant writes.
const Main=preload("res://main.tscn")
var game
var checks:=0
var failures:Array[String]=[]
func check(ok:bool,what:String)->void:
 checks+=1
 if not ok:failures.append(what)
func _initialize()->void:call_deferred("run")
func ticks(n:int)->void:
 for i in n:await physics_frame
func touch(index:int,p:Vector2,pressed:bool,canceled:=false)->void:
 var e:=InputEventScreenTouch.new();e.index=index;e.position=p;e.pressed=pressed;e.canceled=canceled
 root.push_input(e,true)
func drag(index:int,p:Vector2,r:Vector2)->void:
 var e:=InputEventScreenDrag.new();e.index=index;e.position=p;e.relative=r
 root.push_input(e,true)
func center(btn:Button)->Vector2:return btn.get_global_transform_with_canvas()*(btn.size*.5)
func button(action:String)->Button:
 for b:Button in game.hud._buttons:
  if str(b.get_meta("action_name",""))==action and b.is_visible_in_tree():return b
 return null
func wait_state(wanted:String)->bool:
 for i in range(1200):
  if game.state==wanted:return true
  await process_frame
 return false
func run()->void:
 game=Main.instantiate();root.add_child(game);await process_frame
 game.campaign.restore({"version":1,"chapter":15,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","meridian_decision":"broadcast","upgrades":{},"has_checkpoint":true,"graphics":"performance"})
 game.campaign.save_at();game.campaign.save_settings()
 game.hud.action.emit("continue",null);game.hud.action.emit("cinder_begin",null)
 check(await wait_state("cinematic"),"Cinder actual loaded")
 game.hud.action.emit("cinematic_skip",null);game.hud.action.emit("chapter_begin",null)
 check(await wait_state("play"),"Cinder active")
 for e in get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_physics_process(false)
 var vp:=root.get_visible_rect().size
 var start:=Vector2(vp.x*.11,vp.y*.76)
 var delta:=Vector2(0,-74)
 check(not game.hud.owns_pointer(start),"start outside buttons")
 var camera:=button("camera");var attack:=button("attack");var shield:=button("shield")
 check(camera!=null and attack!=null and shield!=null,"actual touch controls")
 # Test one real held input and release at either originating location or over
 # a different button. UI must not steal ownership of the release or activate.
 var cases:Array[Dictionary]=[
  {"name":"ordinary","end":start+delta,"cancel":false},
  {"name":"over_camera","end":center(button("camera")),"cancel":false},
  {"name":"over_attack","end":center(button("attack")),"cancel":false},
  {"name":"over_shield_cancel","end":center(button("shield")),"cancel":true},
  {"name":"outside_view","end":Vector2(-3,-3),"cancel":true}
 ]
 for row in cases:
  touch(0,start,true);drag(0,start+delta,delta);await ticks(14)
  check(game.move_touch==0 and game.player.touch_move.length()>.9,str(row.name)+" real joystick ownership")
  var p:Vector3=game.player.global_position
  var c:String=game.player.camera_mode
  var energy:float=game.player.energy
  touch(0,row.end,false,bool(row.cancel));await ticks(1)
  check(game.move_touch<0 and game.player.touch_move.is_zero_approx(),str(row.name)+" release clears movement")
  await ticks(26)
  var drift:float=Vector2(game.player.global_position.x-p.x,game.player.global_position.z-p.z).length()
  check(drift<1.0,str(row.name)+" post-release braking within one metre "+str(drift))
  check(game.player.camera_mode==c and not game.attack_hold,str(row.name)+" no unintended action")
  print("CINDER_RELEASE_WITNESS ",JSON.stringify({"case":row.name,"drift_m":drift,"move_touch":game.move_touch,"touch_move":str(game.player.touch_move),"camera":game.player.camera_mode}))
 # Genuine simultaneous two fingers: attack still held when movement ends.
 touch(0,start,true);drag(0,start+delta,delta);await ticks(10)
 touch(1,center(button("attack")),true);await ticks(2)
 check(game.attack_hold and game.move_touch==0,"move+attack are independent")
 touch(0,center(button("attack")),false);await ticks(2)
 check(game.move_touch<0 and game.player.touch_move.is_zero_approx() and game.attack_hold,"move release over held attack preserves attack")
 touch(1,center(button("attack")),false);await ticks(2)
 check(not game.attack_hold,"attack finger release")
 # Move+look independent; release look over a button leaves movement.
 touch(0,start,true);drag(0,start+delta,delta);touch(1,Vector2(vp.x*.60,vp.y*.51),true)
 drag(1,Vector2(vp.x*.60+40,vp.y*.51),Vector2(40,0));await ticks(2)
 check(game.move_touch==0 and game.look_touch==1,"move+look ownership")
 touch(1,center(button("camera")),false);await ticks(1)
 check(game.look_touch<0 and game.move_touch==0,"look release over UI")
 touch(0,start,false);await ticks(8)
 check(game.move_touch<0 and not game.attack_hold,"movement final release")
 game.queue_free();game=null;await process_frame;OS.delay_msec(700);await process_frame
 print("CINDER_TOUCH_RELEASE_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures))
 quit(1 if not failures.is_empty() else 0)
