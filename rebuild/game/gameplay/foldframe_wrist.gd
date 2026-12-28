extends RefCounted
## Two of the original Foldframe laminate modules act as real articulated
## wrist assemblies on the first-person camera. They are attached outside the
## original gauntlet rig and never change the attack/aim collision geometry.
var parent:Node3D
var root:Node3D
var plates:Dictionary={}
var pivots:Dictionary={}
var mobile_profile:=false
var last_mix:=0.0
func _detach_scene_ownership(node:Node)->void:
 node.owner=null
 for child in node.get_children():_detach_scene_ownership(child)
func bind(owner:Node3D,low:bool)->bool:
 parent=owner;return set_mobile(low)
func set_mobile(low:bool)->bool:
 if is_instance_valid(root) and mobile_profile==low:return true
 var path:="res://assets/characters/foldframe_armor_mobile.glb" if low else "res://assets/characters/foldframe_armor.glb"
 var pack:=load(path) as PackedScene if ResourceLoader.exists(path) else null
 if pack==null:return false
 var source:=pack.instantiate() as Node3D
 var next:=Node3D.new();next.name="FoldframeWrist"
 var nodes:Dictionary={}
 var joints:Dictionary={}
 var metal:=StandardMaterial3D.new();metal.albedo_color=Color("#92764e");metal.roughness=.65;metal.metallic=.35
 if low:metal.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX;metal.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 var link_mesh:=CylinderMesh.new();link_mesh.top_radius=.012;link_mesh.bottom_radius=.013;link_mesh.height=1.0;link_mesh.radial_segments=8
 for name in ["Rail_L","Rail_R"]:
  var part:=source.find_child(name,true,false) as Node3D
  if not is_instance_valid(part):source.free();next.free();return false
  _detach_scene_ownership(part)
  part.get_parent().remove_child(part);next.add_child(part);nodes[name]=part
  var links:Array[MeshInstance3D]=[]
  for i in 2:
   var link:=MeshInstance3D.new();link.name=str(name)+"_Pivot"+str(i);link.mesh=link_mesh;link.material_override=metal;next.add_child(link);links.append(link)
  joints[name]=links
 source.free()
 if is_instance_valid(root):root.get_parent().remove_child(root);root.queue_free()
 root=next;parent.add_child(root);plates=nodes;pivots=joints;mobile_profile=low
 apply(last_mix,true)
 return true
func apply(mix:float,force:=false)->void:
 if not force and is_equal_approx(last_mix,mix):return
 last_mix=mix
 var a:=smoothstep(0.0,1.0,mix)
 for name in plates:
  var s:float=-1.0 if str(name).ends_with("_L") else 1.0
  var normal:=Vector3(s*.095,.108,-.16)
  var folded:=Vector3(s*.063,.150,-.30)
  var normal_rot:=Vector3(-PI*.5,0,-s*.12)
  var folded_rot:=Vector3(-PI*.5+.15,-s*.10,s*.32)
  plates[name].position=normal.lerp(folded,a)
  plates[name].rotation=normal_rot.lerp(folded_rot,a)
  plates[name].scale=Vector3.ONE*.55
  # A visible linkage supports the deployed module, not a floating plate.
  for i in 2:
   var anchor:=Vector3(s*.074,.080,-.15-.055*i)
   var end:Vector3=plates[name].position+Vector3(0,-.009,.026-.052*i)
   var axis:=end-anchor
   var pivot:MeshInstance3D=pivots[name][i]
   pivot.position=(anchor+end)*.5
   pivot.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis.from_scale(Vector3(1,axis.length(),1))
