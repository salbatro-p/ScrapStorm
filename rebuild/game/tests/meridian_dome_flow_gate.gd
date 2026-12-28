extends SceneTree
const Main=preload("res://main.tscn")
const Layout=preload("res://world/meridian_prism_layout.gd")
var game
var n:=0
var bad:Array[String]=[]
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:bad.append(label);printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func ticks(k:int)->void:
 for _i in k:await physics_frame
func frames(k:int)->void:
 for _i in k:await process_frame
func wait_state(wanted:String)->bool:
 for i in 1500:
  if game.state==wanted:return true
  await process_frame
 return false
func run()->void:
 game=Main.instantiate();root.add_child(game);await frames(3)
 game.campaign.restore({"version":1,"chapter":14,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","has_checkpoint":true,"upgrades":{},"graphics":"performance"})
 game._start_chapter();check(await wait_state("chapter"),"actual Meridian loaded")
 var world:Node=game.world
 var sky:Sky=world._sector_environment.sky
 var sky_mat:=sky.sky_material as PanoramaSkyMaterial
 check(sky_mat!=null and sky_mat.panorama.get_size()==Vector2(1024,512),"actual low texture panorama")
 check(world._sector_environment.ambient_light_source==Environment.AMBIENT_SOURCE_COLOR,"authored lighting not replaced")
 var prism:Node=world.prism_system
 check(prism._flow_material!=null and prism._flow_material.shader.resource_path.ends_with("meridian_signal_halo.gdshader"),"actual shared shader")
 for pair:Dictionary in prism.beams:
  check(pair.outer.material_override==prism._flow_material and pair.inner.material_override==prism._color_core,"same two geometry surfaces, unchanged core")
 game.hud.action.emit("chapter_begin",null);await ticks(4)
 check(game.state=="play","actual level")
 for id in Layout.ORDER:
  var attempts:=0
  while int(prism.orientations[id])!=int(Layout.SOLUTION[id]) and attempts<3:
   attempts+=1
   check(prism.request_turn(id)=="started","actual rotation "+id)
   for i in 50:
    await physics_frame
    if not prism.turns.has(id):break
 prism.refresh_route()
 check(prism.solved and prism.route_segments.size()==4,"actual complete unobstructed optical route")
 var edges: Array=prism.route_segments.duplicate(true)
 var clock:float=prism.signal_clock
 await ticks(30)
 check(prism.signal_clock>clock+.3,"actual shared clock advances while playing")
 check(is_equal_approx(float(prism._flow_material.get_shader_parameter("signal_clock")),prism.signal_clock),"uniform matches production clock")
 check(edges==prism.route_segments,"animation changes no endpoints/raycast")
 game.hud.action.emit("pause",null);await ticks(3)
 var frozen:float=prism.signal_clock
 await ticks(40)
 check(is_equal_approx(frozen,prism.signal_clock),"actual pause freezes visual signal clock")
 game.hud.action.emit("settings",null);game.hud.action.emit("reduced_motion",true);await frames(2)
 game.hud.action.emit("settings_back",null);game.hud.action.emit("resume",null);await ticks(40)
 check(prism.reduced_motion and is_equal_approx(frozen,prism.signal_clock),"reduced motion stays frozen while playing")
 check(edges==prism.route_segments,"reduced motion keeps optical route")
 game.hud.action.emit("pause",null);game.hud.action.emit("settings",null);game.hud.action.emit("reduced_motion",false);game.hud.action.emit("graphics","quality");await frames(2)
 check(sky.sky_material==sky_mat and sky_mat.panorama.get_size()==Vector2(2048,1024),"quality upgrades the same panorama material")
 check(prism.route_segments==edges and prism.solved,"profile switch preserves solved gameplay")
 game.hud.action.emit("graphics","performance");await frames(2)
 check(sky.sky_material==sky_mat and sky_mat.panorama.get_size()==Vector2(1024,512),"reduced texture footprint restored")
 game.hud.action.emit("settings_back",null);game.hud.action.emit("resume",null);await ticks(30)
 check(not prism.reduced_motion and prism.signal_clock>frozen+.3,"clock resumes from frozen phase")
 check(edges==prism.route_segments and prism.solved,"all original beam endpoints still identical")
 game.queue_free();await frames(4);OS.delay_msec(600);await frames(2)
 print("MERIDIAN_DOME_FLOW_GATE ",n-bad.size(),"/",n," failures=",JSON.stringify(bad));quit(1 if bad else 0)
