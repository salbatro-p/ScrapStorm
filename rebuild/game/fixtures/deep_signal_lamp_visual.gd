extends Node
## Visual-only fixture in the production Main, no saved story mutation.
## A/B switch only the two relevant real material shading modes.
const Main=preload("res://main.tscn")
const World=preload("res://world/world.gd")
var game
var images:Dictionary={}
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func frame(name:String)->Image:
 await frames(4)
 var image:=get_viewport().get_texture().get_image()
 if image==null or image.is_empty():push_error("No real pixel image "+name);return null
 var b64:=Marshalls.raw_to_base64(image.save_png_to_buffer())
 for i in range(ceili(float(b64.length())/18000.0)):
  print("LAMP_PNG ",name," ",i," ",b64.substr(i*18000,18000))
 print("LAMP_CAPTURE ",name," ",image.get_width(),"x",image.get_height())
 return image
func set_lamp(on:bool)->void:
 if game.lamp_on!=on:game._action("lamp")
func set_variant(patched:bool)->void:
 var mat:ShaderMaterial=game.world._floor_material
 var parameters:Dictionary={}
 for k in ["sector_style","base_color","accent_color","seam_color","tile_scale","roughness_value","metalness"]:parameters[k]=mat.get_shader_parameter(k)
 mat.shader=World.DEEP_FLOOR_MOBILE_LIT if patched else World.FLOOR_MOBILE
 for k in parameters:mat.set_shader_parameter(k,parameters[k])
 game.world._deep_seal_material.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL if patched else BaseMaterial3D.SHADING_MODE_PER_VERTEX
func pair(name:String)->void:
 for patched in [false,true]:
  set_variant(patched)
  for on in [false,true]:
   set_lamp(on)
   var label:=name+("_new" if patched else "_old")+("_on" if on else "_off")
   images[label]=await frame(label)
func profile(patched:bool,on:bool,rep:int)->void:
 set_variant(patched);set_lamp(on);await frames(6)
 var samples:Array[float]=[]
 var prev:=Time.get_ticks_usec()
 for i in 18:
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec();samples.append(float(now-prev)*.001);prev=now
 var ordered:=samples.duplicate();ordered.sort()
 print("LAMP_PROFILE ",JSON.stringify({"patched":patched,"lamp":on,"rep":rep,"samples":samples,"median_ms":ordered[9],"p95_ms":ordered[17],"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}))
func _ready()->void:
 game=Main.instantiate();add_child(game);await get_tree().process_frame
 game.campaign.graphics="performance"
 game._action("developer_stage",5)
 for i in 600:
  if game.state=="chapter":break
  await get_tree().process_frame
 if game.state!="chapter":push_error("No chapter");return
 game._action("chapter_begin");await frames(4)
 if game.state!="play" or not game.lamp_available:push_error("No live lamp");return
 game.set_process(false);game.set_physics_process(false);game.player.set_physics_process(false)
 game.hud.visible=false
 for e in get_tree().get_nodes_in_group("enemy"):
  if game.live.is_ancestor_of(e):e.set_process(false);e.set_physics_process(false)
 get_viewport().scaling_3d_scale=.6
 await pair("arrival")
 game.player.look(Vector2(0,80.0));await frames(2)
 await pair("downward")
 # No image readback while timing. Alternate order to reduce warm-cache bias.
 for rep in range(2):
  for patched in ([false,true] if rep==0 else [true,false]):
   for on in [false,true]:await profile(patched,on,rep)
 set_variant(true);set_lamp(false);game.hud.visible=true
 print("LAMP_VISUAL_DONE ",images.size())
