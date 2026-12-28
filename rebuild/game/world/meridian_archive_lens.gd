extends RefCounted
## Original suspended optical archive landmark. One opaque vertex-colored mesh,
## no realtime lights, no animation work, no collision or gameplay target.
const IVORY=Color("#b9b3a8")
const BRASS=Color("#b19a70")
const DARK=Color("#3d435b")
const VIOLET=Color("#655676")
const SLATE=Color("#7b8496")
var v:=PackedVector3Array()
var n:=PackedVector3Array()
var c:=PackedColorArray()
func tri(a:Vector3,b:Vector3,d:Vector3,col:Color)->void:
 var normal:Vector3=(d-a).cross(b-a).normalized()
 if normal.is_zero_approx():return
 for p in [a,b,d]:v.append(p);n.append(normal);c.append(col)
func quad(a:Vector3,b:Vector3,d:Vector3,e:Vector3,col:Color)->void:
 tri(a,b,d,col);tri(a,d,e,col)
func pt(r:float,a:float,z:float)->Vector3:return Vector3(cos(a)*r,sin(a)*r,z)
func ring_segment(a:float,b:float,outer:float,inner:float,depth:float,face:Color,side:Color,caps:=true)->void:
 var af:=pt(outer,a,depth);var bf:=pt(outer,b,depth);var cf:=pt(inner,b,depth);var df:=pt(inner,a,depth)
 var ar:=pt(outer,a,-depth);var br:=pt(outer,b,-depth);var cr:=pt(inner,b,-depth);var dr:=pt(inner,a,-depth)
 quad(af,df,cf,bf,face);quad(ar,br,cr,dr,face.darkened(.12))
 quad(af,bf,br,ar,side);quad(df,dr,cr,cf,side.darkened(.13))
 if caps:quad(af,ar,dr,df,BRASS.darkened(.18));quad(bf,cf,cr,br,BRASS.darkened(.18))
func beam(a:Vector3,b:Vector3,width:float,depth:float,col:Color)->void:
 var d:Vector3=(b-a).normalized()
 var u:=d.cross(Vector3.FORWARD).normalized()*width*.5
 if u.is_zero_approx():u=Vector3.RIGHT*width*.5
 var w:=u.normalized().cross(d).normalized()*depth*.5
 var aa:=a-u-w;var ab:=a+u-w;var ac:=a+u+w;var ad:=a-u+w
 var ba:=b-u-w;var bb:=b+u-w;var bc:=b+u+w;var bd:=b-u+w
 quad(aa,ab,ac,ad,col);quad(ba,bd,bc,bb,col)
 quad(aa,ba,bb,ab,col.darkened(.13));quad(ab,bb,bc,ac,col)
 quad(ac,bc,bd,ad,col.lightened(.07));quad(ad,bd,ba,aa,col)
func mesh(high:=false)->ArrayMesh:
 v.clear();n.clear();c.clear()
 # Segmented, double-counterweighted frame. Continuous silhouette at a
 # distance, real visible mechanical gaps close up, no transparencies.
 for i in 12:
  var a:=TAU*float(i)/12.+.027;var b:=TAU*float(i+1)/12.-.027
  var outer:=4.65 if i%3==0 else 4.35
  var face:=IVORY if i%3!=0 else BRASS
  if high:
   for j in 3:
    var f:=lerpf(a,b,float(j)/3.);var t:=lerpf(a,b,float(j+1)/3.)
    ring_segment(f,t,outer,3.66,.55,face,DARK,j==0 or j==2)
   ring_segment(a+.03,b-.03,4.13,4.02,.58,BRASS.darkened(.30),DARK,false)
  else:ring_segment(a,b,outer,3.66,.55,face,DARK)
  if i%3==0:ring_segment(a+.02,b-.02,4.97,4.61,.25,BRASS.darkened(.12),DARK)
 # Six inward-facing ribs physically anchor the central prism within the case.
 for i in 6:
  var angle:=TAU*float(i)/6.
  var radial:=Vector3(cos(angle),sin(angle),0.)
  var tangent:=Vector3(-radial.y,radial.x,0.)
  var start:=radial*3.65;var end:=radial*1.30
  tri(start+tangent*.34+Vector3(0,0,.19),end+tangent*.18+Vector3(0,0,.69),end-tangent*.18+Vector3(0,0,.69),SLATE)
  tri(start+tangent*.34+Vector3(0,0,.19),end-tangent*.18+Vector3(0,0,.69),start-tangent*.34+Vector3(0,0,.19),IVORY.darkened(.15))
  tri(start-tangent*.34+Vector3(0,0,-.19),end-tangent*.18+Vector3(0,0,-.69),end+tangent*.18+Vector3(0,0,-.69),DARK)
  tri(start-tangent*.34+Vector3(0,0,-.19),end+tangent*.18+Vector3(0,0,-.69),start+tangent*.34+Vector3(0,0,-.19),SLATE.darkened(.18))
 # Faceted archival prism—not a glowing interactive receiver. Off-white
 # facets and darker mineral inclusions give it a distinctive readable shape.
 var top:=Vector3(0,3.05,0);var bottom:=Vector3(0,-2.72,0)
 var left:=Vector3(-2.0,0,0);var right:=Vector3(2.0,0,0)
 var front:=Vector3(0,0,1.58);var rear:=Vector3(0,0,-1.44)
 tri(top,left,front,VIOLET);tri(top,front,right,SLATE)
 tri(bottom,front,left,BRASS.darkened(.18));tri(bottom,right,front,VIOLET.darkened(.14))
 tri(top,rear,left,SLATE);tri(top,right,rear,DARK)
 tri(bottom,left,rear,DARK);tri(bottom,rear,right,BRASS.darkened(.22))
 # Mechanical supports terminate at the existing overhead structural vault
 # rib, entirely well above any possible walked/crossed geometry.
 for side in [-1.,1.]:
  var a:=Vector3(side*2.8,3.1,-.2)
  # The existing rib at z=-33 has height 11+15*sin(t*pi).
  var x:float=side*5.1
  var b:=Vector3(x,11.0+15.0*sin((x+63.0)/126.0*PI)-16.0,2.0)
  beam(a,b,.34,.34,DARK)
  beam(a+Vector3(side*.65,.06,.08),a.lerp(b,.64),.18,.20,BRASS)
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=n;arrays[Mesh.ARRAY_COLOR]=c
 var result:=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return result
func build(high:=false)->MeshInstance3D:
 var node:=MeshInstance3D.new();node.name="MeridianArchiveLens";node.mesh=mesh(high);node.position=Vector3(0,16.0,-35.0)
 var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.albedo_color=Color.WHITE
 material.roughness=.48 if high else .73;material.metallic=.37 if high else .10;material.specular_mode=BaseMaterial3D.SPECULAR_SCHLICK_GGX if high else BaseMaterial3D.SPECULAR_DISABLED
 material.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL if high else BaseMaterial3D.SHADING_MODE_PER_VERTEX;material.cull_mode=BaseMaterial3D.CULL_DISABLED
 node.material_override=material;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return node
