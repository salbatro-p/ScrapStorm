extends SceneTree
const Player=preload("res://gameplay/player.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var p=Player.new();p.set_meta("graphics_preset","performance");root.add_child(p);await process_frame
 var a:AnimationPlayer=p.animation
 for n in p.hero_actor.find_children("*","Node3D",true,false):
  if str(n.name).contains("Arm") or str(n.name).contains("Forearm") or str(n.name).contains("Hand"):print("JOINT ",n.name," p=",n.position," r=",n.rotation_degrees," path=",p.hero_actor.get_path_to(n))
 for clip in a.get_animation_list():
  if str(clip).to_lower().ends_with("attack"):
   a.play(clip);a.advance(0)
   print("CLIP ",clip," length ",a.get_animation(clip).length)
   for t in [0.0,.1,.18,.26,.34,.42,.55,.7,.9,1.0]:
    a.seek(t,true)
    var d={}
    for n in p.hero_actor.find_children("*","Node3D",true,false):
     if str(n.name) in ["Arm_R","Arm_L","Forearm_R","Forearm_L","Hand_R","Hand_L"]:
      d[str(n.name)]={"r":str(n.rotation_degrees),"global":str(n.global_position)}
    print("POSE ",t," ",JSON.stringify(d))
 p.queue_free();await process_frame;quit()
