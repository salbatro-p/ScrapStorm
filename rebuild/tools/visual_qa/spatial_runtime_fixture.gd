extends Node
## Renderer-backed verification of actual instance buffers and AABBs.
## Headless Godot dummy backend returns identity and empty boxes; its counts
## alone cannot prove transform or frustum correctness. This fixture runs in
## a real Compatibility/WebGL frame.
const Main=preload("res://main.tscn")
var game
var camera:Camera3D
var busy:=false
var expected:Array[String]=[]
var base_readback:Array[String]=[]
var failures:Array[String]=[]
var checks:=0
const VIEWS=[
 [Vector3(0,1.68,40),Vector3(-23,4.5,22)],
 [Vector3(-21,1.8,12),Vector3(-38,3.2,-5)],
 [Vector3(0,1.72,-31),Vector3(0,3.0,-47)]
]
func check(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures.append(msg)
 print("RENDERER_CHECK ","PASS " if ok else "FAIL ",msg)
func frames(n:int)->void:
 for i in n:await RenderingServer.frame_post_draw
func transform_key(t:Transform3D)->String:
 var a:Array=[]
 for v in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
  a.append_array([roundi(v.x*1000),roundi(v.y*1000),roundi(v.z*1000)])
 return str(a)
func _ready()->void:
 game=Main.instantiate();add_child(game);await frames(5)
 game.campaign.restart();game.campaign.ending="awaken";game.campaign.chapter=10;game.campaign.graphics="performance"
 game._load_sector(5);game._set_state("play");game.hud.show_game();game.player.active=false
 for e in get_tree().get_nodes_in_group("enemy"):e.set_physics_process(false)
 game.set_physics_process(false);game.player.set_physics_process(false);game._refresh_hud()
 camera=Camera3D.new();camera.fov=72;camera.far=160;add_child(camera);camera.make_current()
 for key in game.world._batches:
  for t:Transform3D in game.world._batches[key].transforms:expected.append(transform_key(t))
 expected.sort()
 select(0)
func renderer_signature()->Dictionary:
 var transforms:Array[String]=[];var signatures:Array[String]=[];var boxes:=true;var nonzero:=0;var first_bad:=""
 for b:MultiMeshInstance3D in game.world._render_batch_nodes:
  var mm:=b.multimesh
  var bounds:=mm.get_aabb().grow(.035)
  for i in mm.instance_count:
   var t:=mm.get_instance_transform(i)
   if t.origin.length()>.2:nonzero+=1
   var v:=transform_key(t);transforms.append(v)
   var col:=str(mm.get_instance_color(i)) if mm.use_colors else "-"
   signatures.append(str(mm.mesh.get_instance_id())+"|"+v+"|"+col)
   if not bounds.encloses(t*mm.mesh.get_aabb()):
    boxes=false
    if first_bad.is_empty():first_bad=str(b.name)+" "+str(bounds)+" "+str(t*mm.mesh.get_aabb())
 transforms.sort();signatures.sort()
 return {"poses":transforms,"signature":signatures,"bounds_ok":boxes,"nonzero":nonzero,"first_bad":first_bad}
func select(id:int)->void:
 if busy:return
 busy=true
 var view:=mini(id/2,2)
 var enabled:=id%2==1
 game.world.set_spatial_batch_experiment(enabled)
 var at:Vector3=VIEWS[view][0];var aim:Vector3=VIEWS[view][1]
 camera.global_position=at;camera.look_at(aim,Vector3.UP)
 await frames(5)
 var sig:=renderer_signature()
 if id==0:
  base_readback.assign(sig.signature)
  check(sig.nonzero>950,"real renderer returns authored nonzero world poses")
 check(sig.poses==expected,"actual renderer readback matches 1028 authored source transforms at stage "+str(id))
 check(sig.signature==base_readback,"actual per-instance mesh/colour/pose multiset unchanged stage "+str(id))
 check(sig.bounds_ok,"actual renderer AABB encloses every submitted instance stage "+str(id)+" "+sig.first_bad)
 var count:int=game.world._render_batch_nodes.size()
 check(count==(141 if enabled else 19),"real batch count stage "+str(id))
 print("PROFILE_STAGE ",id," ",JSON.stringify({"stage":id,"partition":enabled,"view":view,"instances":sig.poses.size(),"nonzero":sig.nonzero,"bounds_ok":sig.bounds_ok,"draws":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),"checks":checks,"failures":failures}))
 busy=false
func _input(e:InputEvent)->void:
 if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode>=KEY_0 and e.physical_keycode<=KEY_5:select(e.physical_keycode-KEY_0)
