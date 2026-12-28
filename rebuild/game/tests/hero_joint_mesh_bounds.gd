extends SceneTree
const Player=preload("res://gameplay/player.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var actor:=Player.new();root.add_child(actor);await process_frame
 for n:MeshInstance3D in actor.avatar.find_children("*","MeshInstance3D",true,false):
  if n.mesh:print(n.name," parent=",n.get_parent().name," box=",n.transform*n.mesh.get_aabb())
 actor.queue_free();await process_frame;quit()
