extends RefCounted
## Per-instance material overrides. Never edit shared imported GLB materials.
static func apply_actor(root:Node3D, low:bool)->void:
 if not is_instance_valid(root):return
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
    fast=active.duplicate()
    # Preserve albedo, UV, emission and transparency; disable per-pixel specular.
    if fast.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED:
     fast.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX
     fast.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
     fast.metallic=0.0
    m.set_meta(cached_key,fast)
   m.set_surface_override_material(i,fast)
