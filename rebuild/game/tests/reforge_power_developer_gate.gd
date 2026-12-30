extends SceneTree
const Main=preload("res://main.tscn")
const Campaign=preload("res://gameplay/campaign.gd")
const Powers=preload("res://gameplay/power_catalog.gd")
var game
var checks:=0
var failures:Array[String]=[]
func check(ok:bool,what:String)->void:
 checks+=1
 if not ok:failures.append(what);printerr("FAIL ",what)
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for i in n:await physics_frame
func step(name:String,value:Variant=null)->void:
 game.hud.action.emit(name,value)
func button(name:String,value:Variant=null)->Button:
 for b:Button in game.hud._buttons:
  if b.is_visible_in_tree() and str(b.get_meta("action_name",""))==name and (value==null or b.get_meta("action_value",null)==value):return b
 return null
func center(control:Control)->Vector2:return control.get_global_transform_with_canvas()*(control.size*.5)
func touch(index:int,p:Vector2,pressed:bool)->void:
 var e:=InputEventScreenTouch.new();e.index=index;e.position=p;e.pressed=pressed;root.push_input(e,true)
func drag(index:int,p:Vector2,d:Vector2)->void:
 var e:=InputEventScreenDrag.new();e.index=index;e.position=p;e.relative=d;root.push_input(e,true)
func tap(name:String,value:Variant=null)->void:
 var b:=button(name,value)
 check(is_instance_valid(b),"button "+name+" "+str(value))
 if not is_instance_valid(b):return
 var p:=center(b);touch(7,p,true);await frames(1);touch(7,p,false);await frames(2)
func wait_state(s:String)->bool:
 for i in 240:
  if game.state==s:return true
  await process_frame
 return false
func select_stage(i:int)->void:
 await tap("developer_menu")
 for p in range(i/8):await tap("developer_page",p+1)
 await tap("developer_stage",i)
 check(await wait_state("chapter"),"chapter loaded "+str(i+1))
 check(game.campaign.chapter==i and game.developer_story!=null,"isolated exact stage "+str(i+1))
 await tap("chapter_begin")
 check(await wait_state("play"),"play "+str(i+1))
 await frames(10)
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await frames(5)
 var initial:=Campaign.new();initial.restart();check(initial.save_at(),"seed normal save")
 var sha:=FileAccess.get_sha256(Campaign.SAVE)
 var before:Dictionary=game.campaign.snapshot()
 var thresholds:=[0,2,4,7,8,10]
 for i in range(22):
  var expected:=1
  for threshold in thresholds.slice(1):
   if i>=threshold:expected+=1
  check(Powers.available(i,false).size()==expected,"progression "+str(i+1))
 check(Powers.available(21,true).has("meteor"),"finale unlock")
 for i in range(22):
  await select_stage(i)
  check(game.player.active,"active player "+str(i+1))
  check(game.campaign.mission()==Campaign.CHAPTERS[i],"real mission "+str(i+1))
  check(game.hud.screen=="game","game HUD")
  check(button("magnet")==null and button("attack")!=null and (button("power_next")!=null)==(i>=2) and button("flight")!=null,"compact HUD / no salvage")
  if i==0:
   var d:=center(button("sprint"));var m:=center(game.hud._hud.move_guide)
   check(d.x>root.size.x*.5 and m.x<root.size.x*.5,"dash right, joystick left")
   var energy:float=game.player.energy
   step("magnet");check(game.player.energy==energy and game.held_debris==null,"removed pull throw no charge")
   touch(0,m,true);drag(0,m+Vector2(0,-45),Vector2(0,-45))
   await tap("sprint");await frames(4)
   check(game.move_touch==0 and game.sprint_left>0,"dash independent of move finger")
   touch(0,m,false);await frames(20)
   var y:float=game.player.global_position.y;var peak:=y
   await tap("flight")
   for j in 120:
    await physics_frame
    peak=maxf(peak,game.player.global_position.y)
   print("FLIGHT peak=",peak-y," final=",game.player.global_position.y-y)
   check(peak-y>.25 and peak-y<1.35,"bounded real lift")
   check(absf(game.player.global_position.y-y)<.10 and game.player.is_on_floor(),"safe landing")
  if i==2:
   check(game.selected_power=="arc","default module")
   await tap("power_next");check(game.selected_power=="pulse","unlock pulse and select")
   check(game.power_switch_left>0 and game.player.module_switch_left>0,"actual switch transition")
   check(button("attack").accessibility_name=="COMPRESS","dynamic action caption")
   await frames(40)
   check(game.player.equipped_module=="pulse","wrist lens committed after transition")
   await tap("attack");check(float(game.cooldowns.pulse)>0,"dynamic action executes selected ability")
  if i==5:
   check(game.lamp_available and not game.player.lamp.visible and game.deep_blackout.visible,"chapter 6 optically black at entry")
   check(game.world._sector_environment.ambient_light_energy<.10,"chapter 6 genuine low ambient")
   await tap("lamp");check(game.player.lamp.visible and not game.deep_blackout.visible,"lamp reveals actual scene")
   await tap("lamp");check(not game.player.lamp.visible and game.deep_blackout.visible,"lamp toggles independently")
  if i==8:
   for n in 4:await tap("power_next");await frames(40)
   check(game.selected_power=="plasma","plasma granted after Deep")
   await tap("attack");check(float(game.cooldowns.plasma)>0,"plasma activated")
   check(game.fx.audio_streams.has("plasma"),"original plasma sound loaded")
  if i==12:
   check(not game.player.flight_allowed,"flight cannot bypass crossing")
  step("menu");await frames(4)
  check(game.state=="menu" and game.developer_story==null,"clean sandbox return")
  check(FileAccess.get_sha256(Campaign.SAVE)==sha,"normal save byte-exact")
  check(game.campaign.snapshot()==before,"normal in-memory story unchanged")
 game.queue_free();await frames(5);OS.delay_msec(150);await frames(5)
 print("POWER_DEVELOPER_GATE ",checks-failures.size(),"/",checks," failures=",JSON.stringify(failures));quit(1 if not failures.is_empty() else 0)
