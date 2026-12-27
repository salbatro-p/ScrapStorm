extends RefCounted
## Immutable shared performance variants. A weak cache avoids retaining material
## resources from unloaded sectors. Never edit shared imported GLB materials.
static var _fast_cache:Dictionary={}

## Performance mode has an explicit 3D pixel budget on high-density mobile
## displays. UI and balanced/quality resolution are intentionally unchanged.
static func viewport_scale(profile:String, android:bool, physical_size:Vector2i)->float:
 if profile!="performance":return 1.0
 if android and physical_size.x*physical_size.y>2000000:return 0.60
 return 0.65

static func _fast_variant(active:BaseMaterial3D)->BaseMaterial3D:
 var id:=active.get_instance_id()
 if _fast_cache.has(id):
  var entry:Dictionary=_fast_cache[id]
  if entry.source.get_ref()==active:
   var cached:BaseMaterial3D=entry.variant.get_ref()
   if cached!=null:return cached
 var fast:BaseMaterial3D=active.duplicate()
 # Preserve albedo, UV, emission and transparency; disable per-pixel specular.
 if fast.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED:
  fast.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX
  fast.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
  fast.metallic=0.0
 _fast_cache[id]={"source":weakref(active),"variant":weakref(fast)}
 return fast

static func prune_material_cache()->void:
 for id in _fast_cache.keys():
  var entry:Dictionary=_fast_cache[id]
  if entry.source.get_ref()==null or entry.variant.get_ref()==null:_fast_cache.erase(id)
static func apply_actor(root:Node3D, low:bool)->void:
 if not is_instance_valid(root):return
 prune_material_cache()
 var nodes:Array[Node]=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:nodes.push_front(root)
 for n in nodes:
  var m:=n as MeshInstance3D
  if m.mesh==null:continue
  if not m.has_meta("budget_shadow"):
   m.set_meta("budget_shadow",m.cast_shadow)
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low else m.get_meta("budget_shadow")
  for i in range(m.mesh.get_surface_count()):
   var key:="budget_original_"+str(i)
   if not m.has_meta(key):m.set_meta(key,m.get_surface_override_material(i) if m.get_surface_override_material(i)!=null else false)
   var original:Variant=m.get_meta(key)
   if not low:
    m.set_surface_override_material(i,original if original is Material else null)
    continue
   var active:Material=original if original is Material else m.mesh.surface_get_material(i)
   if not active is BaseMaterial3D:continue
   var cached_key:="budget_fast_"+str(i)
   var fast:BaseMaterial3D=m.get_meta(cached_key) if m.has_meta(cached_key) else null
   if fast==null:
    fast=_fast_variant(active)
    m.set_meta(cached_key,fast)
   m.set_surface_override_material(i,fast)
