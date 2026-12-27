extends Node3D
## Original Afterlight relic. Three physical energy filaments are packed in a
## single mesh and rotate around the cast axis. No per-frame mesh allocation.
const COLOR:=Color("#bfa5ff")
var weave:MeshInstance3D
var beads:Array[MeshInstance3D]=[]
var seal:MeshInstance3D

func _weave_mesh()->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const SEGMENTS:=30
 const SIDES:=6
 for strand_index in range(3):
  var phase:=float(strand_index)*PI
  var center_radius:=0.0 if strand_index==0 else .055
  var tube_radius:=.013 if strand_index==0 else .008
  var color:=Color("#d5c7ff") if strand_index==0 else Color("#9a77ee")
  for i in range(SEGMENTS):
   var a:=float(i)/SEGMENTS;var b:=float(i+1)/SEGMENTS
   for j in range(SIDES):
    var u:=float(j)*TAU/SIDES;var v:=float(j+1)*TAU/SIDES
    for k in [Vector2(a,u),Vector2(a,v),Vector2(b,u),Vector2(a,v),Vector2(b,v),Vector2(b,u)]:
     var angle:float=k.x*TAU*4.5+phase
     var axis:=Vector3(cos(angle),0,sin(angle))*center_radius
     var taper:=.64+.36*sin(PI*k.x)
     var radial:=Vector3(cos(k.y),0,sin(k.y))*tube_radius*taper
     st.set_color(color);st.add_vertex(axis+Vector3.UP*(k.x-.5)+radial)
 return st.commit()

func _ready()->void:
 var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 weave=MeshInstance3D.new();weave.mesh=_weave_mesh();weave.material_override=mat
 weave.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(weave)
 var bead_material:=StandardMaterial3D.new();bead_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 bead_material.albedo_color=Color("#f0c9a3")
 var crystal:=PrismMesh.new();crystal.size=Vector3(.048,.092,.048)
 for i in range(3):
  var bead:=MeshInstance3D.new();bead.mesh=crystal;bead.material_override=bead_material
  bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(bead);beads.append(bead)
 var ring_material:=bead_material.duplicate() as StandardMaterial3D;ring_material.albedo_color=COLOR
 var ring:=TorusMesh.new();ring.inner_radius=.37;ring.outer_radius=.39;ring.rings=32;ring.ring_segments=6
 seal=MeshInstance3D.new();seal.mesh=ring;seal.material_override=ring_material;seal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(seal)
 hide()

func track(a:Vector3,b:Vector3,t:float)->void:
 if a.distance_squared_to(b)<.01:hide();return
 show()
 var d:=b-a;var direction:=d.normalized()
 var rotation:=Basis(Quaternion(Vector3.UP,direction))*Basis(Vector3.UP,t*8.0)
 weave.global_transform=Transform3D(rotation.scaled_local(Vector3(1,d.length(),1)),(a+b)*.5)
 for i in range(beads.size()):
  var k:=fposmod(t*2.2+float(i)/3.0,1.0)
  var spin:=k*TAU*4.5+t*8.0
  beads[i].global_position=a.lerp(b,k)+rotation.x*cos(spin)*.07+rotation.z*sin(spin)*.07
  beads[i].rotation.y=t*5.0+float(i)
 seal.global_transform=Transform3D(rotation,b)
 seal.scale=Vector3.ONE*lerpf(1.25,.75,clampf(t/.95,0.0,1.0))
