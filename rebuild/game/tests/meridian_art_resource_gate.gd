extends SceneTree
const Main=preload("res://main.tscn")
const Optic=preload("res://world/meridian_optic.gd")
var game
var count:=0
var bad:Array[String]=[]
func check(ok:bool,label:String)->void:
 count+=1
 if not ok:bad.append(label);printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
 for _i in n:await process_frame
func ticks(n:int)->void:
 for _i in n:await physics_frame
func mesh_quality(mesh:Mesh,label:String)->void:
 check(mesh.get_surface_count()==1,label+" single draw surface")
 var a:=mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
 check(v.size()==n.size() and v.size()==c.size() and v.size()%3==0,label+" matching arrays")
 for i in range(0,v.size(),3):
  check(v[i].is_finite() and v[i+1].is_finite() and v[i+2].is_finite() and (v[i+1]-v[i]).cross(v[i+2]-v[i]).length_squared()>.00000001,label+" nondegenerate face "+str(i/3))
  for j in 3:check(n[i+j].is_finite() and absf(n[i+j].length()-1.)<.001,label+" finite normal")
func signature(system:Node)->Dictionary:
 var ids:Dictionary={};var transforms:Array=[];var nodes:=0;var triangles:=0
 for node:MeshInstance3D in system.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null:continue
  nodes+=1;ids[node.mesh.get_instance_id()]=true;triangles+=node.mesh.get_faces().size()/3
  transforms.append([str(node.position),str(node.rotation),str(node.scale),node.visible])
 return {"nodes":nodes,"unique":ids.size(),"triangles":triangles,"transforms":transforms}
func size_eq(a:Vector3,b:Vector3)->bool:return a.distance_to(b)<.0001
func run()->void:
 game=Main.instantiate();root.add_child(game);await frames(2)
 game.campaign.restore({"version":1,"chapter":14,"ending":"awaken","afterlight_decision":"transmit","harbor_decision":"blueprints","has_checkpoint":true,"upgrades":{},"graphics":"performance"})
 game._start_chapter()
 for i in 1500:
  if game.state=="chapter":break
  await process_frame
 check(game.state=="chapter","actual live Meridian world")
 var world:Node=game.world
 var lens:=world._visuals.get_node_or_null("MeridianArchiveLens") as MeshInstance3D
 check(lens!=null and not lens.has_meta("high_mesh"),"low lens only on initial performance")
 check(lens.get_aabb().position.y+lens.position.y>9.0 and lens.get_aabb().end.y+lens.position.y<=26.1,"lens above walkable route to existing structural rib")
 check(lens.find_children("*","CollisionObject3D",true,false).is_empty() and lens.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no added collider or shadow pass")
 var low_mesh:Mesh=lens.mesh
 var low_tri:=low_mesh.get_faces().size()/3
 check(low_tri<=300,"bounded mobile lens geometry")
 mesh_quality(low_mesh,"performance lens")
 var floor:StandardMaterial3D=world._meridian_floor_material
 check(floor.albedo_texture.resource_path.ends_with("meridian_archival_albedo.png") and floor.albedo_texture.get_size()==Vector2(512,512),"real 512 floor material")
 check(floor.uv1_scale.is_equal_approx(Vector3(15.5,14,1)) and not floor.normal_enabled,"reduced grazing repeat, mobile no normal fetch")
 var system:Node=world.prism_system
 var normal:=signature(system)
 check(normal.nodes==52 and normal.unique==9 and normal.triangles==3216,"actual resource reuse and lower rendered triangle budget")
 for node:MeshInstance3D in system.find_children("*","MeshInstance3D",true,false):
  if node.has_meta("prism_ring_diameter"):check(node.mesh.rings==18 and node.mesh.ring_segments==5,"actual mobile ring detail")
 check(size_eq(system._station_core_mesh.get_aabb().size,Vector3(.69,.82,.68)) and size_eq(system._endpoint_core_mesh.get_aabb().size,Vector3(.44,.63,.40)),"original exact cartridge envelopes")
 mesh_quality(system._station_core_mesh,"station optic");mesh_quality(system._endpoint_core_mesh,"endpoint optic")
 game.hud.action.emit("chapter_begin",null);await ticks(5)
 check(game.state=="play","actual prism level playable")
 var rotor_id:int=system.rotors["a"].get_instance_id()
 check(system.request_turn("a")=="started","actual rotor starts")
 await ticks(7)
 var orientation:int=system.orientations["a"]
 var progress:float=system.turns["a"].elapsed
 game.hud.action.emit("graphics","quality")
 check(lens.has_meta("high_mesh") and lens.mesh!=low_mesh,"lazy quality geometry")
 var high_mesh:Mesh=lens.mesh
 check(high_mesh.get_faces().size()/3>low_tri and high_mesh.get_faces().size()/3<=900,"bounded quality upgrade")
 mesh_quality(high_mesh,"quality lens")
 check(floor.normal_enabled and floor.normal_texture.resource_path.ends_with("meridian_archival_normal.png") and floor.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,"quality normal and anisotropic filtering")
 check(system.orientations["a"]==orientation and system.turns["a"].elapsed==progress and system.rotors["a"].get_instance_id()==rotor_id,"profile swap preserves live turn")
 await ticks(35)
 check(system.orientations["a"]==1 and not system.turns.has("a"),"normal rotation commits after profile switch")
 game.hud.action.emit("graphics","performance")
 check(lens.mesh==low_mesh and lens.get_meta("high_mesh")==high_mesh,"cached low and high resources reused")
 check(not floor.normal_enabled and signature(system).unique==9,"back to mobile exactly")
 # Actual battle setup now reuses the same meshes, including ward.
 system.setup(false,true,"performance");await ticks(3)
 var battle:=signature(system)
 check(battle.nodes==68 and battle.unique==9 and battle.triangles==4464,"actual battle resource and rendered triangle budget")
 game.queue_free();await frames(4);OS.delay_msec(600);await frames(2)
 print("MERIDIAN_ART_RESOURCE_GATE ",count-bad.size(),"/",count," low_tri=",low_tri," high_tri=",high_mesh.get_faces().size()/3," failures=",JSON.stringify(bad));quit(1 if bad else 0)
