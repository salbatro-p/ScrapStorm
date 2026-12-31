extends Node3D
const World=preload("res://world/world.gd")
func capture(name:String)->void:
 await RenderingServer.frame_post_draw
 var image:=get_viewport().get_texture().get_image()
 var b64:=Marshalls.raw_to_base64(image.save_png_to_buffer())
 for i in range(ceili(float(b64.length())/18000.0)):
  print("LAMP_PNG ",name," ",i," ",b64.substr(i*18000,18000))
 print("LAMP_CAPTURE ",name," ",image.get_width(),"x",image.get_height())
func _ready()->void:
 print("ORBIT_FIXTURE_BOOT")
 var w:=World.new();add_child(w);w.graphics_profile="performance";w.build_sector(4)
 print("ORBIT_FIXTURE_WORLD")
 var camera:=Camera3D.new();add_child(camera);camera.current=true;camera.fov=70.
 for profile in ["performance","quality"]:
  w.set_graphics_profile(profile)
  for point in [Vector3(0,1.65,26),Vector3(7,2.6,0),Vector3(-12,2.2,1)]:
   camera.global_position=point
   camera.look_at(Vector3(0,4,-34) if point.x>=0 else Vector3(-26,6,4.4))
   for i in 3:await get_tree().process_frame
   await capture(profile+"_"+str(int(point.x)))
 print("LAMP_VISUAL_DONE 6")
