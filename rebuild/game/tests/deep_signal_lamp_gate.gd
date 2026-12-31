extends SceneTree
## Same production geometry, material parameters and collider shapes as v22.40.
const World=preload("res://world/world.gd")
const Main=preload("res://main.tscn")
var checks:=0
var fails:=0
func ck(ok:bool,n:String)->void:
 checks+=1
 if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",n)
func _initialize()->void:call_deferred("run")
func run()->void:
 var w:=World.new();w.graphics_profile="performance";root.add_child(w)
 var d:=w.build_sector(3,false,false,false)
 await process_frame
 var floor:MeshInstance3D=w._visuals.get_node("MetricalSurface")
 var seal:MeshInstance3D=w._visuals.get_node("PressureSealFinish")
 var fm:ShaderMaterial=floor.material_override
 var seal_m:StandardMaterial3D=seal.material_override
 var original=World.FLOOR_MOBILE.code.split("\n")
 var patched=World.DEEP_FLOOR_MOBILE_LIT.code.split("\n")
 ck(original.size()==patched.size(),"variant source length maintained")
 for i in range(1,original.size()):
  ck(original[i].replace("vertex_lighting, ","")==patched[i],"identical shader line %d"%i)
 ck(floor.mesh is PlaneMesh and floor.mesh.size==Vector2(80,80),"original ground dimensions")
 ck(floor.mesh.get_faces().size()==6,"ground remains exactly two triangles")
 ck(seal.mesh is QuadMesh and seal.mesh.size==Vector2(7.2,8.4),"preserved pressure seal")
 var counts=w._static.get_child_count()
 ck(counts==54,"original collision structure")
 var original_params:Dictionary={}
 for n in ["sector_style","base_color","accent_color","seam_color","tile_scale","roughness_value","metalness"]:original_params[n]=fm.get_shader_parameter(n)
 for profile in ["performance","balanced","quality","performance"]:
  w.set_graphics_profile(profile);await process_frame
  ck(fm.shader==(World.DEEP_FLOOR_MOBILE_LIT if profile=="performance" else World.FLOOR_SHADER),"correct shader "+profile)
  ck(seal_m.shading_mode==BaseMaterial3D.SHADING_MODE_PER_PIXEL,"seal remains fragment-lit "+profile)
  ck(w._static.get_child_count()==counts,"no collider delta "+profile)
  for n in original_params:ck(fm.get_shader_parameter(n)==original_params[n],"parameter %s %s"%[n,profile])
 for i in range(0,5):
  if i==3:continue
  ck(w._floor_shader_for(i,true)==(World.ORBITAL_DECK_LOW if i==4 else World.FLOOR_MOBILE),"expected independent mobile shader in sector "+str(i))
 w.queue_free();await process_frame
 var game=Main.instantiate();root.add_child(game);await process_frame
 game.campaign.graphics="performance";game._action("developer_stage",5)
 for i in 300:
  if game.state=="chapter":break
  await process_frame
 game._action("chapter_begin");await process_frame
 ck(game.state=="play" and game.campaign.chapter==5 and game.lamp_available,"real stage 6 entry")
 ck(not game.lamp_on and not game.player.lamp.visible,"chapter six starts optically dark")
 game._action("lamp");ck(game.lamp_on and game.player.lamp.visible,"real on action")
 game._action("lamp");ck(not game.lamp_on and not game.player.lamp.visible,"real off action")
 game._action("menu");await process_frame
 ck(game.developer_story==null and game.state=="menu","return to ordinary story")
 game.queue_free();await process_frame
 print("DEEP_SIGNAL_LAMP_GATE ",checks-fails,"/",checks)
 quit(1 if fails else 0)
