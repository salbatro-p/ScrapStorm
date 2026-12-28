extends Node3D
## Real authored signs in real production sectors; matched camera-only
## diagnostic fixtures to verify visible Arabic shaping, not game completion.
const World=preload("res://world/world.gd")
const TARGETS=[
 "FOUNDRY / 01","ORE EXTRACTOR","DORMANCY  / 03","PRESSURE / SEALED",
 "HELM / OBSERVATORY","WITNESS SANCTUARY","TIDE LEDGER // 07",
 "MERIDIAN ARCHIVE  /  08","CONSERVATION ENGINE","TEMPLATE ARCHIVE"
]
var world:Node
var cam:Camera3D
var label:Label3D
var stage:=0
var busy:=false
func _ready()->void:
 world=World.new();world.graphics_profile="performance";add_child(world)
 cam=Camera3D.new();cam.fov=62;cam.near=.05;cam.far=260;add_child(cam);cam.make_current()
 print("WORLD_SIGNS_VISUAL_BOOT")
func _input(e:InputEvent)->void:
 if busy or not e is InputEventKey or not e.pressed or e.echo:return
 if e.physical_keycode==KEY_F1:busy=true;sample()
func sample()->void:
 if stage>=20:busy=false;return
 var index:int=stage/2
 if stage%2==0:
  world.world_language="en";world.build_sector(index)
  await get_tree().process_frame
  label=null
  for l:Label3D in world.find_children("*","Label3D",true,false):
   if l.get_meta("sign_original","")==TARGETS[index]:label=l;break
  if label==null:
   print("WORLD_SIGNS_VISUAL_ERROR missing ",TARGETS[index]);busy=false;return
  var front:Vector3=label.global_transform.basis.z.normalized()
  var distance:=maxf(5.0,float(label.get_meta("sign_size_m"))*16.)
  cam.global_position=label.global_position+front*distance+Vector3(0,-minf(2.0,label.global_position.y*.25),0)
  cam.look_at(label.global_position)
 world.set_static_sign_language("en" if stage%2==0 else "ar")
 for i in 6:await RenderingServer.frame_post_draw
 print("WORLD_SIGNS_VISUAL_FRAME ",JSON.stringify({"id":stage,"sector":index,"language":world.world_language,"original":label.get_meta("sign_original"),"text":label.text,"label_id":str(label.get_instance_id()),"pixel_size":label.pixel_size,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}))
 stage+=1;busy=false
