extends SceneTree
const Player=preload("res://gameplay/player.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var actor:=Player.new();root.add_child(actor);await process_frame
 for n in actor.avatar.find_children("*","Node3D",true,false):
  if n is MeshInstance3D:continue
  print("JOINT ",n.name," ",actor.avatar.get_path_to(n)," local=",n.position," rot=",n.rotation)
 actor.queue_free();await process_frame;quit()
