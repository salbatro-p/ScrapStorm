extends SceneTree
func _initialize():
 call_deferred("go")
func walk(n:Node,data:Dictionary):
 if n is Skeleton3D:
  var bones=[]
  for i in range(n.get_bone_count()): bones.append(n.get_bone_name(i))
  data.skeletons.append({"name":str(n.name),"bone_count":n.get_bone_count(),"bones":bones})
 if n is MeshInstance3D:
  data.meshes.append({"name":str(n.name),"has_skin":n.skin!=null,"skeleton":str(n.skeleton)})
 if n is AnimationPlayer:
  var clips=[]
  for key in n.get_animation_list():
   var a=n.get_animation(key)
   clips.append({"name":str(key),"tracks":a.get_track_count()})
  data.players.append({"name":str(n.name),"clips":clips})
 for c in n.get_children():walk(c,data)
func go():
 var packed=load("res://assets/characters/hero.glb")
 var model=packed.instantiate()
 root.add_child(model)
 var d={"skeletons":[],"meshes":[],"players":[],"legacy":{}}
 walk(model,d)
 for s in ["Torso","Arm.L","Forearm.L","Hand.L","Leg.L","Shin.L","Foot.L","Head"]:
  var n=model.find_child(s,true,false)
  if n==null:n=model.find_child(s.replace(".","_"),true,false)
  d.legacy[s]=str(n.get_class()) if n else ""
 print("V87E_IMPORT_AUDIT ",JSON.stringify(d))
 model.queue_free()
 quit()
