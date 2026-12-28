extends SceneTree
const Artifact=preload("res://gameplay/field_record.gd")
const Catalog=preload("res://gameplay/field_record_catalog.gd")
var n:=0
var fails:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 n+=1
 if not ok:fails.append(label);printerr("FAIL ",label)
func run()->void:
 var stage:=Node3D.new();root.add_child(stage)
 var sectors:Dictionary={}
 var signatures:Dictionary={}
 for spec:Dictionary in Catalog.RECORDS:
  var node:=Artifact.new();node.set_meta("field_sector",spec.sector);node.set_meta("field_record_id",spec.id)
  stage.add_child(node);node.global_position=Vector3(spec.point.x,0,spec.point.y);node.set_caption(spec.title)
  check(node.get_child_count()==4 and node.label.text==spec.title and node.label.visibility_range_end==8.5,"real artifact three meshes and local label "+str(spec.id))
  var meshes:=[node.base.mesh,node.core.mesh,node.indicator.mesh];var signature:Array=[];var tris:=0
  for m:MeshInstance3D in [node.base,node.core,node.indicator]:
   check(m.mesh.get_surface_count()==1 and m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and m.visibility_range_end==36,"bounded artifact draw "+str(spec.id))
   tris+=m.mesh.get_faces().size()/3
   signature.append([m.mesh.get_class(),str(m.mesh.get_aabb().size),str(m.position),str(m.rotation),m.material_override.albedo_color.to_html(false)])
  check(tris<=240,"artifact mobile geometry budget "+str(spec.id))
  var sig:=JSON.stringify(signature)
  if sectors.has(spec.sector):
   check(meshes==sectors[spec.sector],"immutable resources reused within sector "+str(spec.sector))
   check(signatures[spec.sector]==sig,"consistent culture "+str(spec.sector))
  else:sectors[spec.sector]=meshes;signatures[spec.sector]=sig
  node.set_caption(spec.ar)
  check(node.label.text==spec.ar and node.label.text_direction==TextServer.DIRECTION_RTL,"Arabic label "+str(spec.id))
  check(node.find_children("*","CollisionShape3D",true,false).is_empty(),"no collision or ray target change "+str(spec.id))
  node.mark_done();check(node.completed and not node.core.visible and not node.indicator.visible and not node.label.visible and node.base.visible,"collected state unchanged "+str(spec.id))
  print("ARTIFACT_IDENTITY ",JSON.stringify({"sector":spec.sector,"id":spec.id,"triangles":tris,"signature":signature}))
 check(sectors.size()==11,"eleven world families")
 var unique:Dictionary={}
 for sig in signatures.values():unique[sig]=true
 check(unique.size()==11,"all eleven world artifacts have distinct identities")
 check(sectors[9][1] is ArrayMesh and sectors[10][1] is TorusMesh and sectors[8][1] is CylinderMesh,"Foundry fold and Orison resonance do not reuse Cinder core")
 var invalid:=Artifact.new();invalid.set_meta("field_sector",999);stage.add_child(invalid)
 check(invalid.base.mesh==sectors[0][0],"unknown world safe neutral fallback")
 stage.queue_free();await process_frame
 print("FIELD_ARTIFACT_IDENTITY_GATE ",n-fails.size(),"/",n," failures=",fails)
 quit(0 if fails.is_empty() else 1)
