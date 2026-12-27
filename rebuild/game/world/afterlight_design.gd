extends RefCounted
## Echolight Basin: a genuinely larger, terrain-based sixth region.
## Art composition and physical routes share one metric coordinate definition.
## Existing five ship sectors retain their original builders and bounds.
const SKY=preload("res://assets/environment/afterlight_sky.gdshader")
const BOUNDS:=Rect2(-55.0,-50.0,110.0,100.0)
const ROUTE:Array[Vector2]=[Vector2(0,42),Vector2(-23,22),Vector2(22,3),Vector2(-19,-24),Vector2(0,-42)]
const OBJECTIVES:Array[Vector2]=[Vector2(-23,22),Vector2(22,3),Vector2(-19,-24),Vector2(29,-25),Vector2(0,-42)]
const ENEMIES:Array[Vector2]=[Vector2(-4,29),Vector2(-9,9),Vector2(12,16),Vector2(9,-15),Vector2(-28,-36),Vector2(0,-37)]
const CACHE_SITES:Array[Vector2]=[Vector2(-39,37),Vector2(37,35),Vector2(-38,7),Vector2(36,18),Vector2(-39,-12),Vector2(36,-17),Vector2(-33,-39),Vector2(32,-40),Vector2(9,29),Vector2(36,-4)]
const LANDMARK_NAMES:=["Tidal Observatory","Glass Causeway","Seed Prism","Witness Sanctuary"]

static func path_distance(p:Vector2)->float:
 var best:=INF
 for i in range(ROUTE.size()-1):
  var a:=ROUTE[i]
  var b:=ROUTE[i+1]
  var diff:=b-a
  var t:=clampf((p-a).dot(diff)/diff.length_squared(),0.0,1.0)
  best=minf(best,p.distance_to(a+diff*t))
 return best

static func height_at(p:Vector2)->float:
 var ridge:=maxf(0.0,1.15+.70*sin(p.x*.102)+.64*cos(p.y*.115)+.38*sin((p.x+p.y)*.18))
 ridge+=.65*smoothstep(34.0,52.0,absf(p.x))+.45*smoothstep(39.0,49.0,absf(p.y))
 var blend:=smoothstep(4.2,12.0,path_distance(p))
 for site in OBJECTIVES:
  blend=minf(blend,smoothstep(3.5,8.5,p.distance_to(site)))
 return .12+.17*sin(p.y*.055)+ridge*blend

static func point(p:Vector2,dy:=0.0)->Vector3:
 return Vector3(p.x,height_at(p)+dy,p.y)

static func _reserved(p:Vector2,margin:float)->bool:
 if path_distance(p)<4.4+margin:return true
 for site in OBJECTIVES+ENEMIES+CACHE_SITES:
  if p.distance_to(site)<4.0+margin:return true
 return false

static func _terrain(w:Node)->void:
 # 2 metre cells: real sculpted, smoothly sloped terrain (5,500 triangles).
 # Visual and collision triangles are the same coordinates.
 var material:=StandardMaterial3D.new()
 material.resource_name="Echolight geological strata"
 material.vertex_color_use_as_albedo=true
 material.vertex_color_is_srgb=true
 material.roughness=.88
 material.cull_mode=BaseMaterial3D.CULL_BACK
 w._materials["terrain"]=material
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var nx:=55;var nz:=50
 for iz in range(nz):
  for ix in range(nx):
   var a:=Vector2(-55+ix*2,-50+iz*2)
   var b:=a+Vector2(2,0)
   var c:=a+Vector2(0,2)
   var d:=a+Vector2(2,2)
   for p in [a,b,c,b,d,c]:
    var dx:float=(height_at(p+Vector2(.25,0))-height_at(p-Vector2(.25,0)))/.5
    var dz:float=(height_at(p+Vector2(0,.25))-height_at(p-Vector2(0,.25)))/.5
    st.set_normal(Vector3(-dx,1,-dz).normalized())
    st.set_uv(p/3.0)
    var strata:=.5+.5*sin(p.x*.55+sin(p.y*.30)*2.0)
    var grain:=.5+.5*cos(p.y*.25-p.x*.18)
    var shade:=Color("#302e43").lerp(Color("#676175"),strata*.65+grain*.21)
    var route:=1.0-smoothstep(2.8,5.2,path_distance(p))
    shade=shade.lerp(Color("#807d8a"),route*.74)
    # Irregular mineral ribbon, not a road painted across every hill.
    var ribbon:=1.0-smoothstep(.3,2.4,absf(p.x-7.0*sin(p.y*.12)))
    shade=shade.lerp(Color("#386e76"),ribbon*.58*(1.0-route))
    st.set_color(shade)
    st.add_vertex(point(p))
 st.generate_tangents()
 st.index()
 var mesh:=st.commit()
 var terrain:=MeshInstance3D.new();terrain.name="EcholightTerrain";terrain.mesh=mesh;terrain.material_override=material
 terrain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 w._visuals.add_child(terrain)
 var shape:=mesh.create_trimesh_shape()
 shape.backface_collision=true
 var collider:=CollisionShape3D.new();collider.name="EcholightGround";collider.shape=shape
 w._static.add_child(collider)
 w._counts["colliders"]+=1
 w._counts["terrain_triangles"]=nx*nz*2

static func _rough_rock(family:int=0,low:bool=false,mobile:bool=false)->ArrayMesh:
 # Multi-layer fracture profile: 6 uneven strata and 13 radial points.
 # Geometry silhouettes are authored independently for basalt, shale and
 # jagged obsidian. The low overhead keeps geological variety on mobile.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings:Array[Array]=[]
 var sides:=7 if low else 13
 var levels:=[-.50,-.39,-.14,.03,.27,.50] if not low else [-.50,-.14,.27,.50]
 var widths:Array=[.74,.94,1.0,.87,.66,.35] if family==0 else ([.88,1.0,.74,.92,.59,.30] if family==1 else [.66,.88,.92,.72,.46,.18])
 if low:widths=[widths[0],widths[2],widths[4],widths[5]]
 for level in levels.size():
  var ring:Array[Vector3]=[]
  for i in range(sides):
   var a:=float(i)*TAU/sides
   var distortion:=.50*float(widths[level])*(1.0+.19*sin(i*2.67+level*.81+family*1.8)+.06*cos(i*5.0+family))
   ring.append(Vector3(cos(a)*distortion+.09*level/float(levels.size()-1),float(levels[level])+.052*sin(a*2.0+level*.74+family),sin(a)*distortion))
  rings.append(ring)
 if mobile and not low:
  # Retain samples from the actual high-detail strata, including top/bottom.
  # Normalize only bounding extents back to the authored original. This does
  # not alter transforms, the collision representation, or the Quality mesh.
  var before:=AABB(rings[0][0],Vector3.ZERO)
  for row:Array in rings:
   for v:Vector3 in row:before=before.expand(v)
  var reduced:Array[Array]=[]
  for level in [0,1,2,4,5]:
   var row:Array[Vector3]=[]
   for index in [0,1,3,4,6,7,9,10,12]:row.append(rings[level][index])
   reduced.append(row)
  var after:=AABB(reduced[0][0],Vector3.ZERO)
  for row:Array in reduced:
   for v:Vector3 in row:after=after.expand(v)
  var correction:=before.size/after.size
  for row:Array in reduced:
   for i in row.size():row[i]=before.position+(row[i]-after.position)*correction
  rings=reduced;sides=9
 for level in range(rings.size()-1):
  for i in range(sides):
   var n:=(i+1)%sides
   for p in [rings[level][i],rings[level][n],rings[level+1][i],rings[level][n],rings[level+1][n],rings[level+1][i]]:
    st.set_smooth_group(-1);st.set_uv(Vector2(p.x,p.z));st.add_vertex(p)
 for i in range(1,sides-1):
  for p in [rings[-1][0],rings[-1][i],rings[-1][i+1]]:
   st.set_smooth_group(-1);st.set_uv(Vector2(p.x,p.z));st.add_vertex(p)
  for p in [rings[0][0],rings[0][i+1],rings[0][i]]:
   st.set_smooth_group(-1);st.set_uv(Vector2(p.x,p.z));st.add_vertex(p)
 st.generate_normals()
 return st.commit()

static func _rock(w:Node,p:Vector2,scale:Vector3,yaw:float,solid:bool)->void:
 var variant:=posmod(roundi(p.x*11.7+p.y*5.3),3)
 var shape:String=["basalt_rock","shale_rock","obsidian_rock"][variant]
 var material:String=["basalt","shale","obsidian"][variant]
 var pos:=point(p,scale.y*.36)
 w._include(shape,pos,scale,material,Vector3(0,yaw,0))
 if solid:
  w._cyl_collision(pos,minf(scale.x,scale.z)*.78,scale.y*.82)

static func _distant_ridges(w:Node)->void:
 # Two irregular mountain layers well beyond the playable boundary, within
 # the camera's far range. Physically unreachable silhouettes only.
 for band in range(2):
  var radius:=79.0+float(band)*33.0
  var count:=24 if band==0 else 21
  for i in range(count):
   var a:=float(i)*TAU/float(count)+.12*float(band)
   var r:=radius+6.0*sin(float(i)*2.13)
   var h:=17.5+10.0*(.5+.5*sin(i*1.73+band*.8))
   var pos:=Vector3(cos(a)*r,h*.23-1.5,sin(a)*r)
   var variant:=i%3
   w._include(["basalt_distant","shale_distant","obsidian_distant"][variant],pos,Vector3(23.0+8.0*cos(i*.8),h,25.0+5*sin(i)), "distant_ridge" if band==0 else "far_ridge",Vector3(0,a,0))

static func _cliff(w:Node)->void:
 # Natural ridges visibly mark a real continuous world boundary. Colliders
 # are backed by solid geometry rather than transparent invisible walls.
 for side in [-1,1]:
  var x:=float(side)*54
  w._box_collision(Vector3(x,2.6,0),Vector3(3.4,7.2,100))
  for z in range(-48,49,6):
   var p:=Vector2(x+side*1.6,z)
   var height:=5.4+2.8*(.5+.5*sin(z*.37+side))
   _rock(w,p,Vector3(7.8,height,8.6),z*.07,false)
  var zedge:=float(side)*49
  w._box_collision(Vector3(0,2.6,zedge),Vector3(110,7.2,3.4))
  for xx in range(-54,55,6):
   var h:=5.8+3.2*(.5+.5*cos(xx*.28+side))
   _rock(w,Vector2(xx,zedge+side*1.3),Vector3(8.5,h,8),xx*.12,false)

static func _fractured_crystal()->ArrayMesh:
 # Asymmetric six-sided mineral shard with tilted terminal facets,
 # deliberate fracture lines and no duplicated floating cone top.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var bottom:Array[Vector3]=[];var waist:Array[Vector3]=[];var shoulder:Array[Vector3]=[]
 for i in range(6):
  var a:=float(i)*TAU/6.0
  var v:=Vector3(cos(a),0,sin(a))
  bottom.append(v*.30+Vector3(0,-.5,0))
  waist.append(v*(.42+.08*sin(i*2.2))+Vector3(.015,-.19,0))
  shoulder.append(v*(.36+.06*cos(i*2.4))+Vector3(.055,.23+.055*sin(i*1.1),-.02))
 var tip:=Vector3(.15,.50,-.07)
 for i in range(6):
  var j:=(i+1)%6
  for pts in [[bottom[i],waist[i],bottom[j]],[bottom[j],waist[i],waist[j]],[waist[i],shoulder[i],waist[j]],[waist[j],shoulder[i],shoulder[j]],[shoulder[i],tip,shoulder[j]]]:
   for v in [pts[0],pts[2],pts[1]]:
    st.set_smooth_group(-1);st.set_uv(Vector2(v.x,v.y));st.add_vertex(v)
 st.generate_normals();return st.commit()

static func _crystals(w:Node,p:Vector2,scale:float,serial:int)->void:
 for j in range(5):
  var a:=float(j)*TAU/5.0+float(serial)*.71
  var off:=Vector2(cos(a),sin(a))*scale*.52
  var h:=scale*(1.25+.68*sin(a*2.0+serial)*.5)
  var pos:=point(p+off,h*.43)
  var tint:="crystal" if j%3!=0 else "crystal_dark"
  w._include("fractured_crystal",pos,Vector3(scale*.46,h,scale*.41),tint,Vector3(.18*cos(a),a,.21*sin(a)))
  # Thin emission vein instead of fluorescent full-size solid cone.
  w._beam(pos+Vector3(0,-h*.30,scale*.11),pos+Vector3(.03,h*.26,scale*.09),scale*.028,"crystal_tip","cylinder")
 w._cyl_collision(point(p,scale*.7),scale*1.18,scale*1.42)

static func _engraved_column(w:Node,at:Vector3,height:float,diameter:float,tint:String,yaw:float=0.0)->void:
 # Original layered masonry, cap, bevel, dark recessed strip and fine inlays.
 w._column(at+Vector3.UP*.36,diameter*1.32,.72,"dark",false,"octagon")
 w._column(at+Vector3.UP*height*.46,diameter,height*.82,"basalt",false,"octagon")
 w._column(at+Vector3.UP*(height*.86),diameter*1.07,.34,"burnished",false,"octagon")
 w._include("tapered",at+Vector3.UP*(height*.94),Vector3(diameter*.94,height*.12,diameter*.94),"shale")
 for j in range(3):
  var y:=height*(.24+.21*j)
  w._box(at+Vector3(0,y,diameter*.49),Vector3(diameter*.56,.10,.08),"symbol",false,Vector3(0,yaw,0))
 w._box(at+Vector3(0,height*.48,diameter*.49),Vector3(diameter*.17,height*.55,.08),"inset",false,Vector3(0,yaw,0))
 w._box(at+Vector3(0,height*.48,diameter*.54),Vector3(diameter*.065,height*.50,.055),tint,false,Vector3(0,yaw,0))

static func _landmark(w:Node,site:Vector2,kind:int)->void:
 var center:=point(site)
 w._column(center+Vector3.UP*.012,7.8,.025,"inset",false,"octagon")
 # Inlaid broken perimeter sections, thin luminous inscriptions.
 for i in range(12):
  var a:=float(i)*TAU/12.0
  if i%3==2:continue
  var b:=a+TAU/12.0*.63
  w._beam(center+Vector3(cos(a)*3.55,.045,sin(a)*3.55),center+Vector3(cos(b)*3.55,.045,sin(b)*3.55),.075,"cool")
 if kind==0:
  # Indexed stone map: eighteen chart lines and nodes tell the instrument's
  # astronomical purpose; all follow the native terrain profile.
  var points:Array[Vector2]=[]
  for i in range(9):
   var t:=float(i)*TAU/9.0+.21
   var radius:=2.15+.52*sin(i*2.6)
   points.append(site+Vector2(cos(t),sin(t))*radius)
  for i in range(points.size()):
   w._beam(point(points[i],.065),point(points[(i+3)%points.size()],.065),.035,"burnished")
   w._column(point(points[i],.07),.17,.09,"crystal_tip",false,"hexagon")
  for i in range(12):
   var a:=i*TAU/12.0
   var r:=Vector2(cos(a),sin(a))
   w._beam(point(site+r*4.05,.06),point(site+r*4.65,.06),.05,"symbol")
  # Observatory: carved stone pylons with an original tilted armillary,
  # several thin meridians and constellation indices, not a giant neon ring.
  for side in [-1,1]:
   var p:=site+Vector2(float(side)*5.9,0)
   var at:=point(p)
   _engraved_column(w,at,7.1,2.15,"crystal_tip")
   w._cyl_collision(at+Vector3.UP*3.5,2.1,7.0)
   w._beam(at+Vector3(0,1.3,0),at+Vector3(-side*2.1,6.8,0),.54,"burnished","octagon")
   w._beam(at+Vector3(0,1.5,1.14),at+Vector3(-side*1.8,6.0,.75),.14,"trim")
  var top:=center+Vector3.UP*6.6
  w._include("thin_ring",top,Vector3(7.6,7.6,7.6),"burnished",Vector3(PI*.5,-.25,.12))
  w._include("thin_ring",top,Vector3(6.55,6.55,6.55),"trim",Vector3(1.0,.85,-.17))
  w._include("thin_ring",top,Vector3(5.45,5.45,5.45),"cool",Vector3(1.75,-.52,.30))
  for i in range(12):
   var theta:=i*TAU/12.0
   var pos:=top+Vector3(3.6*cos(theta),3.6*sin(theta),.21)
   w._box(pos,Vector3(.15,.42,.15),"symbol",false,Vector3(0,0,theta))
  w._include("sphere",top,Vector3(1.35,1.35,1.35),"amber")
  w._include("thin_ring",top,Vector3(2.1,2.1,2.1),"body",Vector3(PI*.5,0,0))
  w._label("TIDAL OBSERVATORY",center+Vector3(0,2.7,1.8),.44,"symbol")
 elif kind==1:
  # Polarity lattice: visibly separated dark-glass tesserae form a different
  # floor pattern from the Observatory's circular chart.
  for ix in range(-3,4):
   for iz in range(-3,4):
    var p:=site+Vector2(ix*.66+(.33 if iz%2 else 0.0),iz*.62)
    if p.distance_to(site)>2.5:continue
    w._include("hexagon",point(p,.04),Vector3(.56,.055,.56),"crystal_dark" if (ix+iz)%3 else "inset")
  for side in [-1,1]:
   var a:=site+Vector2(side*3.0,-2.7);var b:=site+Vector2(side*3.0,2.7)
   w._beam(point(a,.10),point(b,.10),.07,"burnished")
  # Glass Causeway: low segmented hexagonal basin and leaning crystal
  # buttresses with detached glass facets, completely distinct silhouette.
  for i in range(6):
   var a:=float(i)*TAU/6.0
   var p:=site+Vector2(cos(a),sin(a))*6.8
   var b:=a+TAU/6.0
   var near:=site+Vector2(cos(a),sin(a))*5.55
   var far:=site+Vector2(cos(b),sin(b))*5.55
   w._beam(point(near,.09),point(far,.09),.15,"burnished")
   if path_distance(p)<3.7:continue
   var at:=point(p)
   w._column(at+Vector3.UP*.5,2.9,1.0,"basalt",true,"hexagon")
   w._include("fractured_crystal",at+Vector3.UP*2.9,Vector3(1.65,5.2,1.65),"crystal",Vector3(.10,a,.19))
   for j in range(2):
    w._include("fractured_crystal",at+Vector3(cos(a+j)*.85,1.9,sin(a+j)*.85),Vector3(.85,2.7,.85),"crystal_dark",Vector3(.18,a,.12))
   w._beam(at+Vector3(0,1.5,.6),at+Vector3(.12,4.9,.54),.08,"crystal_tip")
  w._column(center+Vector3.UP*.024,4.1,.048,"shale",false,"hexagon")
  w._label("GLASS CAUSEWAY",center+Vector3(0,2.3,-3.1),.44,"symbol",PI)
 elif kind==2:
  # Triangular archive seal. Three radial circuits lead to the central glyph.
  for i in range(3):
   var a:=float(i)*TAU/3.0+.6
   var b:=a+TAU/3.0
   for r in [1.65,3.2,4.5]:
    var p:Vector2=site+Vector2(cos(a),sin(a))*float(r)
    var q:Vector2=site+Vector2(cos(b),sin(b))*float(r)
    w._beam(point(p,.07),point(q,.07),.044,"symbol")
   var dir:=Vector2(cos(a),sin(a))
   for j in range(4):
    var p:=site+dir*(2.0+j*.62)
    w._box(point(p,.085),Vector3(.15,.10,.29),"amber",false,Vector3(0,-a,0))
  # Seed Prism: three asymmetric ancient monoliths frame a hovering seed.
  # Triangular suspension rails distinguish the silhouette from Observatory.
  var tips:Array[Vector3]=[]
  for i in range(3):
   var a:=float(i)*TAU/3.0+.6
   var p:=site+Vector2(cos(a),sin(a))*6.4
   if path_distance(p)<3.8:continue
   var at:=point(p)
   var h:=6.8+float(i)*1.1
   _engraved_column(w,at,h,2.55,"warm")
   w._cyl_collision(at+Vector3.UP*h*.48,2.45,h*.96)
   var tip:=at+Vector3(0,h,0);tips.append(tip)
   w._beam(tip,center+Vector3(0,9.4,0),.34,"burnished","octagon")
   w._beam(tip-Vector3.UP*.35,center+Vector3(0,8.9,0),.08,"warm")
  for i in range(tips.size()-1):w._beam(tips[i],tips[i+1],.42,"trim","octagon")
  w._include("fractured_crystal",center+Vector3.UP*8.0,Vector3(2.45,4.0,2.45),"amber",Vector3(PI*.85,.55,0))
  w._include("thin_ring",center+Vector3.UP*6.5,Vector3(4.7,.65,4.7),"burnished")
  w._label("SEED PRISM",center+Vector3(0,2.55,1.3),.46,"symbol")

static func _sanctuary(w:Node)->void:
 var site:=Vector2(0,-40);var center:=point(site)
 # Monumental split gateway with an engraved suspended spindle, distinct
 # from the armillary and triangular seed. Open central movement axis.
 for i in range(8):
  var a:=float(i)*TAU/8.0
  var p:=site+Vector2(cos(a),sin(a))*9.2
  if absf(p.x)<4.0 or p.y<-47.0:continue
  var base:=point(p)
  _engraved_column(w,base,8.4+float(i%3)*.65,2.7,"crystal_tip")
  w._cyl_collision(base+Vector3.UP*4.4,2.45,8.8)
 for side in [-1,1]:
  var at:=point(site+Vector2(side*6.7,-2.7))
  # Massive sloped ribs behind the standing columns, exact visible width.
  w._beam(at+Vector3(0,5.0,0),center+Vector3(side*1.4,12.0,-2.7),2.15,"basalt","octagon")
  w._beam(at+Vector3(0,5.0,1.1),center+Vector3(side*1.4,11.6,-1.7),.23,"burnished")
  w._beam(center+Vector3(side*1.4,11.5,-2.7),center+Vector3(side*1.0,7.1,-2.7),.45,"trim")
 w._include("fractured_crystal",center+Vector3(0,9.6,-2.4),Vector3(2.4,4.8,2.4),"crystal",Vector3(PI,.58,0))
 w._include("fractured_crystal",center+Vector3(0,7.1,-2.4),Vector3(.76,2.2,.76),"crystal_tip",Vector3(PI,.58,0))
 for i in range(12):
  var a:=i*TAU/12.0
  var b:=a+TAU/12.0*.78
  w._beam(center+Vector3(cos(a)*8.0,.06,sin(a)*8.0),center+Vector3(cos(b)*8.0,.06,sin(b)*8.0),.12,"burnished")
  w._beam(center+Vector3(cos(a)*5.9,.07,sin(a)*5.9),center+Vector3(cos(b)*5.9,.07,sin(b)*5.9),.045,"cool")
 w._label("WITNESS SANCTUARY",center+Vector3(0,5.9,-1.0),.55,"symbol")

static func _dock(w:Node)->void:
 var site:=Vector2(0,44)
 var center:=point(site)
 # Broken survey craft forms a clear arrival landmark and makes the
 # planet's scale legible. Landing legs outside the walkable central route.
 for side in [-1,1]:
  var at:=point(site+Vector2(side*7.5,1))
  w._box(at+Vector3.UP*1.9,Vector3(5.0,3.8,8.8),"body",true,Vector3(0,side*.15,0))
  w._include("tapered",at+Vector3.UP*4.4,Vector3(4.5,2.2,6.7),"burnished",Vector3(PI*.5,0,0))
  w._box(at+Vector3(0,2.0,-4.6),Vector3(3.2,.46,.16),"windowdark")
  for j in range(4):
   w._box(at+Vector3(-1.45+j*.96,2.0,-4.71),Vector3(.73,.28,.09),"cool")
  for j in range(5):
   w._box(at+Vector3(side*2.56,1.05+j*.43,1.3),Vector3(.15,.21,2.5),"trim")
  w._include("cylinder",at+Vector3(0,2.65,4.7),Vector3(2.5,1.55,2.5),"inset",Vector3(PI*.5,0,0))
  w._include("ring",at+Vector3(0,2.65,5.2),Vector3(2.2,2.2,2.2),"warm",Vector3(PI*.5,0,0))
  w._beam(at+Vector3(side*2.2,.2,3.3),at+Vector3(side*4.0,2.6,2.0),.55,"oxide")
  w._beam(at+Vector3(side*2.2,.2,-3.3),at+Vector3(side*4.0,2.6,-2.0),.55,"oxide")
 w._label("ASTERION / SURVEY",center+Vector3(0,3.6,2.0),.55,"symbol",PI)

static func _atmosphere(w:Node)->void:
 var env:=Environment.new();env.background_mode=Environment.BG_SKY
 var sky:=Sky.new();var mat:=ShaderMaterial.new();mat.shader=SKY;sky.sky_material=mat
 env.sky=sky;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#b2b6d1");env.ambient_light_energy=.43
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.tonemap_exposure=1.0
 env.fog_enabled=true;env.fog_light_color=Color("#766a82");env.fog_density=.0065;env.fog_sky_affect=.15
 w._sector_environment=env;w._closed_sky=sky
 var environment:=WorldEnvironment.new();environment.name="EcholightAtmosphere";environment.environment=env
 w._generated.add_child(environment)
 var light:=DirectionalLight3D.new();light.name="DirectionalLight3D";light.rotation_degrees=Vector3(-34,42,0)
 light.light_color=Color("#ffe4c4");light.light_energy=.90;light.shadow_enabled=true
 light.directional_shadow_max_distance=65.0;light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 w._generated.add_child(light)

static func populate(w:Node)->Dictionary:
 _atmosphere(w)
 _terrain(w)
 w._meshes["basalt_rock"]=_rough_rock(0)
 w._meshes["shale_rock"]=_rough_rock(1)
 w._meshes["obsidian_rock"]=_rough_rock(2)
 w._meshes["fractured_crystal"]=_fractured_crystal()
 w._meshes["basalt_distant"]=_rough_rock(0,true)
 w._meshes["shale_distant"]=_rough_rock(1,true)
 w._meshes["obsidian_distant"]=_rough_rock(2,true)
 _distant_ridges(w)
 _cliff(w)
 var rng:=RandomNumberGenerator.new();rng.seed=1280643
 var placed:=0
 var crystal_count:=0
 for i in range(145):
  var p:=Vector2(rng.randf_range(-47,47),rng.randf_range(-42,43))
  var size:=rng.randf_range(1.8,4.6)
  if _reserved(p,size*.76):continue
  _rock(w,p,Vector3(size,rng.randf_range(.8,2.7)*size*.7,size*rng.randf_range(.76,1.26)),rng.randf()*TAU,true)
  placed+=1
 for i in range(72):
  var p:=Vector2(rng.randf_range(-46,46),rng.randf_range(-41,40))
  if _reserved(p,2.1):continue
  _crystals(w,p,rng.randf_range(.65,1.55),i);crystal_count+=1
 # Scattered weathered shards break up empty foreground and soften the gap
 # between large silhouettes. Near-ground decoration never creates blockers.
 for i in range(108):
  var x:=fposmod(float(i)*37.437,94.0)-47.0
  var z:=fposmod(float(i)*29.719,86.0)-43.0
  var p:=Vector2(x,z)
  if _reserved(p,.45):continue
  var h:=.11+.13*(.5+.5*sin(i*3.77))
  var r:=.30+.43*(.5+.5*cos(i*9.1))
  w._include("shale_distant" if i%3==0 else "basalt_distant",point(p,h*.36),Vector3(r,h,r*.8),"shale" if i%3==0 else "basalt",Vector3(0,i*.76,0))
 _dock(w)
 for i in range(3):_landmark(w,OBJECTIVES[i],i)
 _sanctuary(w)
 # Small path beacons placed on the heightfield, no invisible blockers.
 for i in range(ROUTE.size()-1):
  var a:=ROUTE[i];var b:=ROUTE[i+1];var dx:=(b-a).normalized()
  var count:=maxi(1,int(a.distance_to(b)/4.5))
  var side:=Vector2(-dx.y,dx.x)
  for j in range(count):
   var p:=a.lerp(b,float(j)/count)
   for s in [-1,1]:
    var pos:=point(p+side*float(s)*2.6,.038)
    w._include("cube",pos,Vector3(.14,.05,.65),"cool",Vector3(0,atan2(dx.x,dx.y),0))
 for i in CACHE_SITES.size():w._cache(point(CACHE_SITES[i]),i,5)
 w._counts["basalt_formations"]=placed
 w._counts["crystal_clusters"]=crystal_count
 var objectives:Array[Vector3]=[]
 for p in OBJECTIVES:objectives.append(point(p))
 var enemies:Array[Vector3]=[]
 for p in ENEMIES:enemies.append(point(p,.15))
 return {"spawn":point(ROUTE[0],.15),"objective_positions":objectives,"enemy_positions":enemies,"bounds":BOUNDS,
  "sector_name":"Echolight Basin","sector_code":"EL–06","landmark":"Witness Sanctuary","landmarks":LANDMARK_NAMES}
