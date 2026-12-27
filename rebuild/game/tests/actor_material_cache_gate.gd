extends SceneTree
const Budget=preload("res://gameplay/render_budget.gd")
var checks:=0
var failures:=0
func check(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CHECK ","PASS " if ok else "FAIL ",msg)
func _initialize()->void:call_deferred("run")
func run()->void:
 check(is_equal_approx(Budget.viewport_scale("performance",true,Vector2i(2408,1080)),0.60),"high density A13 performance budget")
 check(is_equal_approx(Budget.viewport_scale("performance",true,Vector2i(1600,720)),0.65),"lower density mobile retains scale")
 check(is_equal_approx(Budget.viewport_scale("performance",false,Vector2i(2408,1080)),0.65),"desktop and Web performance unchanged")
 for p in ["balanced","quality"]:check(is_equal_approx(Budget.viewport_scale(p,true,Vector2i(2408,1080)),1.0),p+" preserves full resolution")
 var mesh:=BoxMesh.new()
 var original:=StandardMaterial3D.new()
 original.albedo_color=Color(.8,.3,.2)
 original.metallic=.6
 original.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
 mesh.material=original
 var instances:Array[MeshInstance3D]=[]
 for i in range(25):
  var node:=MeshInstance3D.new();node.mesh=mesh;root.add_child(node);instances.append(node)
  Budget.apply_actor(node,true)
 var fast:=instances[0].get_surface_override_material(0) as StandardMaterial3D
 check(fast!=null and fast!=original,"original immutable")
 check(fast.albedo_color==original.albedo_color and fast.metallic==0.0,"fast variant preserves color and intended shading")
 check(is_equal_approx(original.metallic,.6) and original.shading_mode==BaseMaterial3D.SHADING_MODE_PER_PIXEL,"original values unchanged")
 for n in instances:check(n.get_surface_override_material(0)==fast,"same actual material resource across actor surfaces")
 check(Budget._fast_cache.size()==1,"1 cache entry not 25 copies")
 for n in instances:
  Budget.apply_actor(n,false)
  check(n.get_surface_override_material(0)==null,"balanced restores original surface")
  Budget.apply_actor(n,true)
  check(n.get_surface_override_material(0)==fast,"performance toggle reuses variant")
 for n in instances:n.queue_free()
 instances.clear();fast=null;mesh=null;original=null
 await process_frame
 Budget.prune_material_cache()
 check(Budget._fast_cache.is_empty(),"weak cache drops unused resources after unload")
 print("ACTOR_MATERIAL_CACHE_GATE %d/%d"%[checks-failures,checks])
 quit(1 if failures else 0)
