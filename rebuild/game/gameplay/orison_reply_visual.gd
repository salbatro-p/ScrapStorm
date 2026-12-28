extends Node3D
## Two original encoded signal presentations, with the same bounded geometry.
## A single authored quad-strip surface, no collision, no realtime lights.
const SHADER=preload("res://assets/effects/orison_reply_signal.gdshader")
var material:ShaderMaterial
var mesh_instance:MeshInstance3D
var vertices:=PackedVector3Array()
var colors:=PackedColorArray()
var uvs:=PackedVector2Array()
var _last_quiet:=false
var _last_reduced:=false
var _last_phase:=-1.0
func _ready()->void:
 material=ShaderMaterial.new();material.shader=SHADER
 material.set_shader_parameter("quiet",false);material.set_shader_parameter("reduced_motion",false);material.set_shader_parameter("progress",0.0);_last_phase=0.0
 mesh_instance=MeshInstance3D.new();mesh_instance.name="ReplyProjection";mesh_instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mesh_instance.mesh=_create_signal();mesh_instance.material_override=material;add_child(mesh_instance)
func _point(radius:float,angle:float,z:=0.0)->Vector3:
 return Vector3(cos(angle)*radius,sin(angle)*radius,z)
func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,phase:float,category:float)->void:
 for v in [a,b,c,a,c,d]:
  vertices.append(v);colors.append(col);uvs.append(Vector2(phase,category))
func _arc(radius:float,width:float,start:float,end:float,steps:int,col:Color,phase:float,category:float)->void:
 for i in steps:
  var a:=lerpf(start,end,float(i)/steps);var b:=lerpf(start,end,float(i+1)/steps)
  _quad(_point(radius-width,a),_point(radius+width,a),_point(radius+width,b),_point(radius-width,b),col,phase,category)
func _ray(a:Vector3,b:Vector3,width:float,col:Color,phase:float,category:float)->void:
 var dir:=b-a
 if dir.length_squared()<.000001:return
 var side:=Vector3(-dir.y,dir.x,0).normalized()*width
 _quad(a-side,a+side,b+side,b-side,col,phase,category)
func _create_signal()->ArrayMesh:
 vertices.clear();colors.clear();uvs.clear()
 # Seven deliberately spaced arcs, each an authored identity in the reply.
 for i in 7:
  var a:=TAU*float(i)/7.0;var b:=TAU*float(i+1)/7.0
  var t:=.18+float(i)*.075
  _arc(1.92,.038,a+.045,b-.045,12,Color("#72ecd6"),t,.9)
  _arc(1.72,.021,a+.075,b-.075,10,Color("#e6c68d"),t+.025,.9)
  _ray(_point(.82,a),_point(1.65,a),.019,Color("#b8ffee"),t,.9)
 # Inner signal lens remains the focus in quiet mode.
 _arc(.74,.042,0.0,TAU,64,Color("#baf9e8"),.04,.25)
 _arc(.46,.022,0.0,TAU,40,Color("#d6e4ff"),.10,.25)
 for i in 12:
  var a:=TAU*float(i)/12.0
  _ray(_point(.94,a),_point(1.12,a),.021,Color("#e9f7e6"),.12+float(i)*.034,.35)
 # A distinct square for all voices, and a two-bar listening glyph for quiet.
 for i in 4:
  var a:=PI*.25+float(i)*PI*.5
  _ray(_point(.28,a),_point(.28,a+PI*.5),.018,Color("#ffffff"),.60,.20)
 for x in [-.10,.10]:
  _ray(Vector3(x,-.18,.06),Vector3(x,.18,.06),.042,Color("#ddd6ff"),.60,.035)
 var data:=[];data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=vertices;data[Mesh.ARRAY_COLOR]=colors;data[Mesh.ARRAY_TEX_UV]=uvs
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data);return mesh
func set_presentation(choice:String,t:float,reduced:bool)->void:
 if material==null:return
 var quiet:=choice=="quiet_interval"
 var phase:=clampf(t,0.0,1.0)
 if quiet!=_last_quiet:
  _last_quiet=quiet;material.set_shader_parameter("quiet",quiet)
 if phase!=_last_phase:
  _last_phase=phase;material.set_shader_parameter("progress",phase)
 if reduced!=_last_reduced:
  _last_reduced=reduced;material.set_shader_parameter("reduced_motion",reduced)
