extends SceneTree
const World=preload("res://world/world.gd")
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;if not ok:fails+=1
 print("CHECK ","PASS " if ok else "FAIL ",label)
func run()->void:
 var w=World.new();root.add_child(w);w.graphics_profile="performance";var d=w.build_sector(6);await physics_frame
 var deck:MeshInstance3D=w._visuals.get_node("HarborDeckFinish")
 check(deck!=null and deck.mesh.get_surface_count()==1,"single shared deck finish mesh")
 var a:Array=deck.mesh.surface_get_arrays(0);var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var norms:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var cols:PackedColorArray=a[Mesh.ARRAY_COLOR]
 check(vs.size()==108 and uv.size()==108 and norms.size()==108,"three complete quays thirty-six visual triangles")
 var tints:Dictionary={}
 var proper:=true
 for i in vs.size():
  var p:Vector3=vs[i]
  if norms[i].y>.99:
   proper=proper and absf(p.y-.15)<.00001 and uv[i].distance_to(Vector2(p.x,p.z)*.25)<.00001
   tints[str(cols[i])]=true
 check(proper and tints.size()==3,"world-scale 4m UV and distinct terrace tint")
 var no_channel:=true
 for i in range(0,vs.size(),3):
  var p:Vector3=(vs[i]+vs[i+1]+vs[i+2])/3.0
  no_channel=no_channel and (p.z>=22 or (p.z>=-10 and p.z<=14) or p.z<=-18)
 check(no_channel,"no decorative surface over either gap")
 var m:StandardMaterial3D=deck.material_override
 check(m.albedo_texture!=null and m.albedo_texture.get_size()==Vector2(512,512) and m.normal_texture==null and m.roughness_texture==null,"actual mobile one-sample texture")
 var tex:=m.albedo_texture;var mesh:=deck.mesh;var colliders:int=w._static.get_child_count()
 w.set_graphics_profile("quality");await process_frame
 check(m.normal_enabled and m.normal_texture!=null and m.roughness_texture!=null and m.albedo_texture==tex,"quality uses original authored normal/roughness")
 w.set_graphics_profile("performance");await process_frame
 check(deck.mesh==mesh and m.albedo_texture==tex and m.normal_texture==null and m.roughness_texture==null,"same deck surface and shared texture after switch")
 check(w._static.get_child_count()==colliders and d.build_report.colliders==48,"no new collision or movement change")
 w.queue_free();await process_frame
 print("HARBOR_DECK_FINISH_GATE ",checks-fails,"/",checks);quit(1 if fails else 0)
