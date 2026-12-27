extends SceneTree
const World=preload("res://world/world.gd")
var checks:=0;var failures:=0
func _initialize()->void:call_deferred("run")
func check(b:bool,s:String)->void:
 checks+=1;if not b:failures+=1
 print("CHECK ","PASS " if b else "FAIL ",s)
func collider_state(world:Node)->Array[String]:
 var result:Array[String]=[]
 for n in world.find_children("*","CollisionShape3D",true,false):
  if n.shape==null:continue
  result.append(str(n.global_transform)+"|"+n.shape.get_class()+"|"+str(n.shape.get_debug_mesh().get_aabb()))
 result.sort()
 return result
func instance_transforms(world:Node)->Array[String]:
 var result:Array[String]=[]
 for n in world.find_children("Batch_*","MultiMeshInstance3D",true,false):
  for i in range(n.multimesh.instance_count):
   result.append(n.multimesh.mesh.get_class()+"|"+str(n.multimesh.mesh.get_aabb())+"|"+str(n.multimesh.get_instance_transform(i)))
 result.sort()
 return result
func report(world:Node)->Dictionary:
 var nodes=world.find_children("Batch_*","MultiMeshInstance3D",true,false)
 var count:=0
 for n in nodes:count+=n.multimesh.instance_count
 var lights=world.find_children("*","OmniLight3D",true,false)
 var on:=0
 for l in lights:
  if l.visible:on+=1
 var shadows:=0
 for d in world.find_children("*","DirectionalLight3D",true,false):
  if d.shadow_enabled:shadows+=1
 return {"batches":nodes.size(),"instances":count,"local_lights":on,"shadow_lights":shadows}
func run()->void:
 var w=World.new();root.add_child(w)
 for i in range(5):
  w.graphics_profile="balanced";var d=w.build_sector(i);await process_frame
  var x=collider_state(w);var poses=instance_transforms(w);var before=report(w)
  w.set_graphics_profile("performance");await process_frame;await process_frame
  var low=report(w)
  var y=collider_state(w)
  check(x==y,"sector "+str(i)+" all collider transforms and sizes identical")
  check(before.instances==low.instances and instance_transforms(w)==poses,"sector "+str(i)+" preserves all static render mesh bounds and instance transforms")
  check(low.batches<before.batches,"sector "+str(i)+" draw-submission batches reduced")
  check(low.local_lights==0 and low.shadow_lights==0,"sector "+str(i)+" bounded mobile light passes")
  w.set_graphics_profile("quality");await process_frame;await process_frame
  var restored=report(w)
  check(restored.batches==before.batches and restored.instances==before.instances,"sector "+str(i)+" quality restores exact instance count and original batches")
  check(restored.local_lights==before.local_lights and restored.shadow_lights==before.shadow_lights,"sector "+str(i)+" restores original illumination")
  check(collider_state(w)==x and instance_transforms(w)==poses,"sector "+str(i)+" restoration leaves physics and instances intact")
  print("BUDGET ",JSON.stringify({"sector":i,"balanced":before,"performance":low,"restored":restored,"collider_poses":x.size()}))
 w.queue_free();await process_frame;print("RENDER_BUDGET_GATE ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
