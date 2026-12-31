extends RefCounted
## Orbit-only modular hardware, original silhouette and calibrated old platform footprints.
const ART=preload("res://world/reforge_sector_art.gd")
const FG=preload("res://world/reforge_foreground_art.gd")
const GRAPHITE=Color("#283440")
const TITANIUM=Color("#677a82")
const CERAMIC=Color("#c0b6a2")
const COPPER=Color("#99704a")
const SOLAR=Color("#182c4b")
const LIGHT=Color("#9ad2df")

# Convex clipped-corner panel, with bevels authored by separate rings. Its
# frame and solar glass have independent surface elevations and materials.
static func shell(a,center:Vector3,basis:Basis,w:float,h:float,d:float,col:Color,cut:float)->void:
 var points:Array[Vector2]=[Vector2(-w*.5+cut,-h*.5),Vector2(w*.5-cut,-h*.5),Vector2(w*.5,-h*.5+cut),Vector2(w*.5,h*.5-cut),Vector2(w*.5-cut,h*.5),Vector2(-w*.5+cut,h*.5),Vector2(-w*.5,h*.5-cut),Vector2(-w*.5,-h*.5+cut)]
 var top:PackedVector3Array=[];var lower:PackedVector3Array=[]
 for v in points:
  top.append(center+basis*Vector3(v.x*.98,d*.5,v.y*.98))
  lower.append(center+basis*Vector3(v.x,-d*.5,v.y))
 for j in points.size():
  var k:=(j+1)%points.size()
  FG.tri(a,center+basis*Vector3(0,d*.5,0),top[k],top[j],basis.y,col)
  FG.tri(a,center-basis*Vector3(0,d*.5,0),lower[j],lower[k],-basis.y,col.darkened(.25))
  var n:Vector3=(top[k]-top[j]).cross(lower[j]-top[j]).normalized()
  FG.quad(a,top[j],top[k],lower[k],lower[j],n,col.darkened(.16))

static func bank(a,x:float,z:float,side:float)->void:
 # The solid foundation retains the old 10.4×8.4×2.2m box exactly.
 a.box(Vector3(x,1.1,z),Vector3(10.4,2.2,8.4),GRAPHITE)
 shell(a,Vector3(x,2.37,z),Basis.IDENTITY,10.,8.,.37,CERAMIC,.55)
 for sx in [-1.,1.]:
  for zz in [-1.,1.]:
   a.box(Vector3(x+sx*4.25,1.12,z+zz*3.33),Vector3(1.25,1.5,.72),TITANIUM)
 # Hydraulic bearing and two tilted bifurcated photovoltaic sails.
 a.pillar(Vector3(x,3.8,z),Vector3(2.65,2.85,2.65),GRAPHITE)
 a.pillar(Vector3(x,5.18,z),Vector3(3.4,.55,3.4),TITANIUM)
 a.pillar(Vector3(x,5.55,z),Vector3(1.8,.42,1.8),COPPER)
 for branch in [-1.,1.]:
  var center:=Vector3(x+branch*4.05,7.1,z)
  var b:=Basis.from_euler(Vector3(.19*sin(z),0,branch*.60))
  a.beam(Vector3(x,5.4,z),center,.68,.72,TITANIUM)
  a.beam(Vector3(x,3.7,z+2.2),center+b*Vector3(-branch*2.6,-.2,2.2),.38,.4,GRAPHITE)
  shell(a,center,b,7.6,9.5,.42,TITANIUM,.7)
  shell(a,center+b*Vector3(0,.26,0),b,7.19,9.08,.16,SOLAR,.64)
  # Three electrically isolated panel sections, inset sapphire faces.
  for k in range(3):
   var offset:=-2.92+k*2.92
   shell(a,center+b*Vector3(0,.36,offset),b,6.98,2.74,.065,SOLAR.lightened(.06*(k%2)),.38)
   a.box(center+b*Vector3(0,.409,offset+1.41),Vector3(7.03,.09,.095),COPPER,b.get_euler())
   for i in range(-3,4):
    a.box(center+b*Vector3(i*.96,.407,offset),Vector3(.025,.02,2.65),Color("#455871"),b.get_euler())
  for k in [-1.,1.]:
   a.beam(center+b*Vector3(k*3.46,.48,-3.95),center+b*Vector3(k*3.46,.48,3.95),.13,.12,CERAMIC)
   a.beam(center+b*Vector3(k*2.5,-.34,-3.9),center+b*Vector3(k*2.5,-.34,3.9),.32,.3,GRAPHITE)
  a.box(center+b*Vector3(0,-.34,0),Vector3(3.1,.2,1.3),GRAPHITE,b.get_euler())
 a.box(Vector3(x,1.45,z+4.25),Vector3(3.4,1.0,.18),GRAPHITE)
 a.box(Vector3(x,1.68,z+4.38),Vector3(1.7,.20,.07),LIGHT,Vector3.ZERO,true)

# The old collision boxes are retained exactly by world.gd. Reface them as
# the observation helm: layered docking collar, angled ceramics and real
# segmented optical shutters. No new portal or passable aperture.
static func helm(a)->void:
 var b:=Basis(Vector3.RIGHT,PI*.5)
 for side in [-1.,1.]:
  var x:float=side*14.4*.53
  a.box(Vector3(x,.56,-34.5),Vector3(3.25,1.12,5.3),GRAPHITE)
  a.box(Vector3(x,12.9*.47,-35.5),Vector3(2.6,12.9*.94,3.5),GRAPHITE)
  shell(a,Vector3(x,6.18,-33.50),b,2.45,11.4,.46,CERAMIC,.65)
  shell(a,Vector3(x,6.35,-33.21),b,1.30,8.3,.10,GRAPHITE,.36)
  a.beam(Vector3(x-side*.22,3.0,-33.12),Vector3(x-side*.22,9.7,-33.12),.13,.16,COPPER)
  a.beam(Vector3(x+side*.28,5.0,-33.10),Vector3(x+side*.28,8.8,-33.10),.09,.12,LIGHT,true)
  a.beam(Vector3(x,10.0,-35.2),Vector3(side*4.8,13.1,-35.2),1.7,1.35,TITANIUM)
 a.box(Vector3(0,12.9,-35.8),Vector3(17.4,1.2,3.),GRAPHITE)
 shell(a,Vector3(0,12.88,-33.5),b,14.0,1.05,.45,TITANIUM,.32)
 # Original central 10×7×4.4 solid bulkhead, with raised front collar.
 a.box(Vector3(0,3.5,-36.5),Vector3(10.,7.,4.4),GRAPHITE)
 shell(a,Vector3(0,6.35,-34.12),b,11.9,11.15,.32,TITANIUM,1.05)
 shell(a,Vector3(0,6.35,-33.86),b,10.75,10.1,.25,GRAPHITE,.90)
 # 24 individually beveled arcuate segments, like structural telescope shutters.
 for k in 24:
  var t:=TAU*k/24.;var u:=TAU*(k+1)/24.
  var p:=Vector3(cos(t)*4.75,6.35+sin(t)*4.36,-33.59)
  var q:=Vector3(cos(u)*4.75,6.35+sin(u)*4.36,-33.59)
  a.beam(p,q,.44,.45,CERAMIC if k%3!=0 else COPPER)
  a.beam(p+Vector3(0,0,.23),q+Vector3(0,0,.23),.075,.10,LIGHT,true)
  var r:=Vector3(cos(t+.22)*1.58,6.35+sin(t+.22)*1.45,-33.46)
  var s:=Vector3(cos(u+.22)*1.58,6.35+sin(u+.22)*1.45,-33.46)
  FG.quad(a,p,q,s,r,Vector3.BACK,TITANIUM.darkened(.10*(k%3)))
  a.beam(p,r,.052,.09,GRAPHITE)
 shell(a,Vector3(0,6.35,-33.32),b,3.05,2.92,.14,Color("#15232f"),.48)
 # Central status stripe, intentionally sealed and readable.
 a.box(Vector3(0,6.35,-33.22),Vector3(2.09,.12,.09),COPPER,Vector3.ZERO,true)

static func install(world:Node3D)->void:
 var root:=Node3D.new();root.name="OrbitalServiceHardware";root.set_meta("non_gameplay",true);world._generated.add_child(root)
 var a=ART.Assembly.new()
 helm(a)
 for side in [-1.,1.]:
  for z in [24.,4.4,-18.]:
   if side<0 and z==4.4:continue
   bank(a,side*26,z,side)
 # An off-deck communications collar, silhouetted against the planet.
 # All spine/collar members are behind the original inaccessible north edge.
 for side in [-1.,1.]:
  a.beam(Vector3(side*31,1,-43),Vector3(side*23,13,-45),2.1,2.8,GRAPHITE)
  a.beam(Vector3(side*23,13,-45),Vector3(side*12,24,-48),1.8,2.1,TITANIUM)
  a.beam(Vector3(side*31,3,-43.2),Vector3(side*15,24,-48.2),.26,.41,COPPER)
  for i in 4:
   var p:=Vector3(side*(30-i*3.5),3.5+i*4.6,-43-i*1.1)
   a.box(p,Vector3(1.9,.6,.9),CERAMIC,Vector3(0,0,-side*.54))
 for i in 28:
  var u:=PI*float(i)/28.;var v:=PI*float(i+1)/28.
  var p:=Vector3(cos(u)*13,15+sin(u)*13,-48)
  var q:=Vector3(cos(v)*13,15+sin(v)*13,-48)
  a.beam(p,q,1.10,1.6,TITANIUM)
  a.beam(p+Vector3(0,0,.91),q+Vector3(0,0,.91),.14,.19,LIGHT,true)
  if i%4==0:a.beam(p,p+Vector3(0,2.,-1.8),.44,.66,GRAPHITE)
 a.finish(root,world.graphics_profile=="performance","edge_of_ship")
 for node:MeshInstance3D in root.get_children():
  var mat:=node.material_override as StandardMaterial3D
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  mat.albedo_texture=null
 root.set_meta("triangles",a.triangles+a.signal_triangles)
 world._counts["orbital_hardware_triangles"]=a.triangles+a.signal_triangles
 world._counts["orbital_hardware_draws"]=root.get_child_count()

static func apply_profile(world:Node3D,profile:String)->void:
 var root:Node=world._generated.get_node_or_null("OrbitalServiceHardware")
 if not root:return
 var mesh:MeshInstance3D=root.get_node_or_null("StructuralSilhouette")
 if not mesh:return
 var mat:=mesh.material_override as StandardMaterial3D
 var low:=profile=="performance"
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if low else BaseMaterial3D.SHADING_MODE_PER_PIXEL
 mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED if low else BaseMaterial3D.SPECULAR_SCHLICK_GGX
 mat.normal_enabled=false
 mat.normal_texture=null
 mat.metallic=.0 if low else .48
 mat.roughness=.64 if low else .40
