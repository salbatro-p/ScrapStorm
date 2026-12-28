extends SceneTree
const Main=preload("res://main.tscn")
var game
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for i in n:await process_frame
func inspect(system:Node)->Dictionary:
 var mesh_ids:Dictionary={}
 var surface_count:=0;var tris:=0;var visible:=0;var transforms:Array=[]
 for node:MeshInstance3D in system.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null:continue
  mesh_ids[node.mesh.get_instance_id()]=node.mesh.get_faces().size()/3
  surface_count+=node.mesh.get_surface_count()
  tris+=node.mesh.get_faces().size()/3
  if node.visible:visible+=1
  transforms.append([str(node.position),str(node.rotation),str(node.scale),node.visible])
 return {"nodes":transforms.size(),"unique_mesh_resources":mesh_ids.size(),"unique_triangles":sum_int(mesh_ids.values()),"instances_triangles":tris,"surfaces":surface_count,"visible":visible,"transforms":transforms}
func sum_int(values:Array)->int:
 var total:=0
 for v in values:total+=int(v)
 return total
func run()->void:
 game=Main.instantiate();root.add_child(game);await frames(3)
 game.campaign.restore({"version":1,"chapter":14,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","has_checkpoint":true,"upgrades":{},"graphics":"performance"})
 game._start_chapter()
 for i in 1500:
  if game.state=="chapter":break
  await process_frame
 if game.state!="chapter":quit(2);return
 var system:Node=game.world.prism_system
 var rows:Array=[]
 for battle in [false,true]:
  var times:Array=[]
  for j in 21:
   var start:=Time.get_ticks_usec();system.setup(false,battle,"performance");var elapsed:=Time.get_ticks_usec()-start
   if j>0:times.append(elapsed)
   await frames(2)
  times.sort()
  var r:=inspect(system);r["battle"]=battle;r["setup_median_usec"]=times[10];r["setup_p95_usec"]=times[19]
  rows.append(r)
 game.queue_free();await frames(4);OS.delay_msec(700);await frames(2)
 print("PRISM_RESOURCE_PROBE ",JSON.stringify(rows));quit(0)
