extends SceneTree
const Main=preload("res://main.tscn")
const Blackout=preload("res://gameplay/deep_blackout.gd")
var game
var c:=0
var f:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,n:String)->void:
 c+=1
 if not ok:f+=1
 print("CHECK ","PASS " if ok else "FAIL ",n)
func frames(n:int)->void:
 for i in n:await process_frame
func stage(i:int)->void:
 game._action("developer_stage",i)
 for j in 300:
  if game.state=="chapter":break
  await process_frame
 game._action("chapter_begin");await frames(3)
func run()->void:
 root.size=Vector2i(1280,720)
 game=Main.instantiate();root.add_child(game);await frames(3)
 var black=game.deep_blackout
 ck(black.layer<game.hud.layer and black.curtain.color==Color.BLACK,"opaque world curtain under HUD")
 ck(black.curtain.mouse_filter==Control.MOUSE_FILTER_IGNORE and black.curtain.focus_mode==Control.FOCUS_NONE,"never consumes player touches")
 ck(not black.visible,"menu not blacked out")
 for i in range(22):
  ck(Blackout.applies(3,i,"story")==(i==5),"exact chapter scope "+str(i+1))
 ck(not Blackout.applies(3,5,"expedition") and not Blackout.applies(2,5,"story"),"no unrelated sector or mode")
 await stage(5)
 ck(game.state=="play" and not game.lamp_on and black.visible and not game.player.lamp.visible,"chapter 6 starts completely dark")
 var player_id:int=game.player.get_instance_id()
 var enemy:Node3D
 for e in get_nodes_in_group("enemy"):enemy=e;break
 ck(is_instance_valid(enemy),"real chapter enemies exist")
 var hp:float=enemy.health
 ck(enemy.deep_dark_idle,"ordinary chapter enemy opts into dark idle")
 var emissive_count:=0
 for item:MeshInstance3D in enemy._model.find_children("*","MeshInstance3D",true,false):
  for i in item.mesh.get_surface_count():
   var material:=item.get_active_material(i) as BaseMaterial3D
   if material!=null and material.emission_enabled:
    emissive_count+=1
    ck(material.emission_energy_multiplier<=.12001,"idle emission is dim in actual model")
    ck(material!=item.mesh.surface_get_material(i),"imported original material not mutated")
 ck(emissive_count>0,"real emissive surfaces sampled")
 ck(enemy._light_mat.emission_energy_multiplier>0.12,"attack tell material kept bright")
 ck(not game._optical_target_readable(enemy),"aim HUD cannot reveal enemies in blackout")
 game._action("lamp");ck(game.lamp_on and game.player.lamp.visible and not black.visible,"actual lamp reveals live 3D")
 ck(game.player.get_instance_id()==player_id and enemy.health==hp,"no actor rebuild or damage change")
 game._action("lamp");ck(not game.lamp_on and black.visible,"real switch returns to opaque blackout")
 game._action("camera","tpp");await frames(5)
 ck(black.visible and game.player.camera_mode=="tpp","TPP still dark")
 game._action("camera","fpp");await frames(5)
 ck(black.visible and game.player.camera_mode=="fpp","FPP still dark")
 game._action("pause");ck(black.visible,"pause remains dark behind HUD")
 game._action("menu");ck(not black.visible and game.state=="menu","no black curtain after exit")
 await stage(6);ck(not game.lamp_available and not black.visible,"chapter 7 Frost unaffected")
 game._action("menu")
 await stage(7)
 ck(game.lamp_on and not black.visible,"other Deep chapter retains existing behavior")
 game._action("lamp");ck(not black.visible,"chapter 8 not affected")
 game._action("menu")
 await stage(0);ck(not black.visible,"chapter 1 unaffected")
 game._action("menu");game.queue_free();await frames(2)
 print("DEEP_BLACKOUT_GATE ",c-f,"/",c)
 quit(1 if f else 0)
