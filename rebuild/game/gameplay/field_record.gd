extends Node3D
## Local exploration collectible. No new collision bodies, ray target, or teleport.
var completed:=false
var title:=""
var label:Label3D
var core:MeshInstance3D
var base:MeshInstance3D
var indicator:MeshInstance3D
const ARABIC_FONT=preload("res://assets/ui/fonts/world_arabic.tres")
# A distinct material/shape family per culture, all with three shared meshes.
static var _families:Dictionary={}
const PALETTES:=[
 ["23353e","d5ad75","c6b1ff"], # Iron: stencilled archive cassette.
 ["54352b","c4804e","ffcc88"], # Rust: heat-baked mould token.
 ["345a66","a8d5e5","c2f4ff"], # Frost: cryogenic storage capsule.
 ["172f3b","607d81","83f4de"], # Deep: pressure gauge.
 ["384653","d5c295","fff1b7"], # Edge: observatory plate.
 ["28283d","8b7ebc","e3c7ff"], # Echolight: mineral witness.
 ["2d504d","c9b98e","9ffbe1"], # Harbor: recovered slate.
 ["393449","bd9b65","cfa3ed"], # Meridian: optical draft seal.
 ["3e302c","b68c56","f5d38b"], # Cinder: laminated shift token.
 ["1b3038","b69968","7df1d0"], # Foundry: a hinged form pattern.
 ["29364e","c1d4e8","e7d5ff"] # Orison: a listener's resonance seal.
]
func _box(size:Vector3)->BoxMesh:
 var m:=BoxMesh.new();m.size=size;return m
func _cylinder(radius:float,height:float,segments:int)->CylinderMesh:
 var m:=CylinderMesh.new();m.top_radius=radius;m.bottom_radius=radius;m.height=height;m.radial_segments=segments;m.rings=0;return m
func _prism(size:Vector3)->PrismMesh:
 var m:=PrismMesh.new();m.size=size;return m
func _ring(inner:float,outer:float,segments:int)->TorusMesh:
 var m:=TorusMesh.new();m.inner_radius=inner;m.outer_radius=outer;m.rings=segments;m.ring_segments=6;return m
## Authored open-book fold pattern: two angled metal facets share a hinge.
## Three meshes total per record, one surface each, no extra light/collision.
func _folded_pattern()->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var left:=[Vector3(-.27,.04,-.20),Vector3(0,.17,-.20),Vector3(0,.17,.20),Vector3(-.27,.04,.20)]
 var right:=[Vector3(0,.17,-.20),Vector3(.27,-.03,-.20),Vector3(.27,-.03,.20),Vector3(0,.17,.20)]
 for vertices in [left,right]:
  # Both sides are explicitly modeled as a thin folded plate.
  var bottom:Array[Vector3]=[]
  for v:Vector3 in vertices:bottom.append(v-Vector3.UP*.045)
  for tri in [[0,2,1],[0,3,2]]:
   for i in tri:st.add_vertex(vertices[i])
  for tri in [[0,1,2],[0,2,3]]:
   for i in tri:st.add_vertex(bottom[i])
  for i in range(4):
   var j:=(i+1)%4
   for v:Vector3 in [vertices[i],vertices[j],bottom[j],vertices[i],bottom[j],bottom[i]]:st.add_vertex(v)
 st.generate_normals();return st.commit()
func _tone(hex:String,shaded:bool=true)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=Color(hex);m.roughness=.42;m.metallic=.20
 if not shaded:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.emission_enabled=true;m.emission=m.albedo_color;m.emission_energy_multiplier=.18
 return m
func _make_family(sector:int)->Dictionary:
 var shape:Array=[_box(Vector3(.63,.31,.43)),_box(Vector3(.47,.075,.36)),_prism(Vector3(.15,.20,.12))]
 var centers:Array=[Vector3(0,.16,0),Vector3(0,.337,0),Vector3(0,.48,.11)]
 var rotations:Array=[Vector3.ZERO,Vector3(-.16,0,0),Vector3.ZERO]
 match sector:
  1:
   shape=[_cylinder(.30,.31,8),_cylinder(.23,.085,8),_cylinder(.075,.20,6)]
   centers=[Vector3(0,.16,0),Vector3(0,.35,0),Vector3(0,.48,0)]
  2:
   shape=[_cylinder(.28,.30,6),_prism(Vector3(.38,.24,.38)),_prism(Vector3(.13,.19,.13))]
   centers=[Vector3(0,.155,0),Vector3(0,.405,0),Vector3(0,.56,0)]
   rotations=[Vector3.ZERO,Vector3(0,PI*.25,0),Vector3(0,PI*.25,0)]
  3:
   shape=[_cylinder(.31,.31,10),_cylinder(.24,.095,12),_box(Vector3(.065,.16,.18))]
   centers=[Vector3(0,.16,0),Vector3(0,.35,0),Vector3(0,.42,.045)]
   rotations=[Vector3.ZERO,Vector3.ZERO,Vector3(0,.5,0)]
  4:
   shape=[_cylinder(.32,.26,8),_cylinder(.25,.095,8),_prism(Vector3(.21,.16,.21))]
   centers=[Vector3(0,.135,0),Vector3(0,.31,0),Vector3(0,.43,0)]
   rotations=[Vector3.ZERO,Vector3(0,PI*.25,0),Vector3(0,PI*.25,0)]
  5:
   shape=[_cylinder(.31,.22,5),_prism(Vector3(.39,.42,.31)),_cylinder(.065,.13,5)]
   centers=[Vector3(0,.115,0),Vector3(0,.41,0),Vector3(.09,.62,0)]
   rotations=[Vector3.ZERO,Vector3(0,.4,.13),Vector3(0,.4,.13)]
  6:
   shape=[_box(Vector3(.68,.27,.44)),_box(Vector3(.54,.085,.33)),_box(Vector3(.43,.035,.07))]
   centers=[Vector3(0,.14,0),Vector3(0,.29,0),Vector3(0,.345,.1)]
   rotations=[Vector3.ZERO,Vector3(-.12,0,0),Vector3.ZERO]
  7:
   shape=[_cylinder(.36,.25,3),_prism(Vector3(.36,.30,.40)),_box(Vector3(.11,.035,.34))]
   centers=[Vector3(0,.13,0),Vector3(0,.39,0),Vector3(0,.59,.035)]
   rotations=[Vector3(0,PI*.5,0),Vector3(0,PI*.5,.06),Vector3(0,PI*.25,0)]
  8:
   shape=[_box(Vector3(.64,.17,.48)),_cylinder(.24,.28,9),_box(Vector3(.42,.065,.10))]
   centers=[Vector3(0,.09,0),Vector3(0,.32,0),Vector3(0,.50,0)]
   rotations=[Vector3.ZERO,Vector3(0,PI*.20,.1),Vector3(0,.37,0)]
  9:
   shape=[_box(Vector3(.62,.20,.48)),_folded_pattern(),_box(Vector3(.045,.045,.38))]
   centers=[Vector3(0,.105,0),Vector3(0,.30,0),Vector3(0,.492,0)]
   rotations=[Vector3.ZERO,Vector3(0,.28,0),Vector3(0,.28,0)]
  10:
   shape=[_cylinder(.29,.20,6),_ring(.22,.29,12),_cylinder(.075,.18,8)]
   centers=[Vector3(0,.105,0),Vector3(0,.49,0),Vector3(0,.49,0)]
   rotations=[Vector3.ZERO,Vector3(PI*.5,0,0),Vector3(0,0,PI*.5)]
 var palette:Array=PALETTES[sector]
 return {"mesh":shape,"pos":centers,"rot":rotations,"materials":[_tone(palette[0]),_tone(palette[1]),_tone(palette[2],false)]}
func _ready()->void:
 var requested:=int(get_meta("field_sector",0))
 var sector:=requested if requested>=0 and requested<PALETTES.size() else 0
 if not _families.has(sector):_families[sector]=_make_family(sector)
 var family:Dictionary=_families[sector]
 base=make_part(family.mesh[0],family.materials[0],family.pos[0]);base.rotation=family.rot[0]
 core=make_part(family.mesh[1],family.materials[1],family.pos[1]);core.rotation=family.rot[1]
 indicator=make_part(family.mesh[2],family.materials[2],family.pos[2]);indicator.rotation=family.rot[2]
 label=Label3D.new();label.pixel_size=.004;label.font_size=30;label.outline_size=6;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.position.y=.83;label.modulate=Color("#b9f7e6") if bool(get_meta("epilogue",false)) else Color("#f2e4ff")
 label.visibility_range_end=8.5;label.visibility_range_end_margin=.5;label.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
 add_child(label);set_caption(title)
func make_part(mesh:Mesh,material:Material,at:Vector3)->MeshInstance3D:
 var node:=MeshInstance3D.new();node.mesh=mesh;node.material_override=material;node.position=at;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.visibility_range_end=36;node.visibility_range_end_margin=1.5
 add_child(node)
 return node
func set_caption(value:String)->void:
 title=value
 if not is_instance_valid(label):return
 var rtl:=false
 for i in range(value.length()):
  var code:=value.unicode_at(i)
  if code>=0x600 and code<=0x8ff:rtl=true;break
 label.font=ARABIC_FONT if rtl else null
 label.text_direction=TextServer.DIRECTION_RTL if rtl else TextServer.DIRECTION_AUTO
 label.text=value
func mark_done()->void:
 completed=true
 if is_instance_valid(core):core.hide()
 if is_instance_valid(indicator):indicator.hide()
 if is_instance_valid(label):label.hide()
